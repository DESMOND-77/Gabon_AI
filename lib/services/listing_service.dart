import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/services/notification/notification_service.dart';
import 'package:gabonai/core/constants/app_constants.dart';

class ListingService extends ChangeNotifier {
  List<ListingModel> _listings = [];
  bool _isLoading = false;
  bool _isFromCache = false;

  List<ListingModel> get listings => _listings;
  bool get isLoading => _isLoading;
  bool get isFromCache => _isFromCache;

  List<ListingModel> get approvedListings =>
      _listings.where((l) => l.status == ListingStatus.approved).toList();

  List<ListingModel> get pendingListings =>
      _listings.where((l) => l.status == ListingStatus.pending).toList();

  List<ListingModel> getUserListings(String userId) =>
      _listings.where((l) => l.creatorId == userId).toList();

  /// Load listings from cache first, then fetch from Firebase
  Future<void> loadListings() async {
    _isLoading = true;
    notifyListeners();

    try {
      // try to fetch from Firebase in the background
      try {
        await _fetchListingsFromFirebase();
        _isFromCache = false;
      } catch (e) {
        debugPrint('Failed to fetch listings from Firebase: $e');

        // try to load from SharedPreferences cache
        final prefs = await SharedPreferences.getInstance();
        final listingsJson = prefs.getString(AppConstants.listingsKey);

        if (listingsJson != null) {
          _listings = (json.decode(listingsJson) as List)
              .map((e) => ListingModel.fromJson(e))
              .toList();
          _isFromCache = true;
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Failed to load listings: $e');
      
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetch all listings from Firebase Firestore
  Future<void> _fetchListingsFromFirebase() async {
    try {
      final firebaseListings = await FirestoreService.getAllCategories();

      if (firebaseListings.isNotEmpty) {
        _listings = firebaseListings.map((data) {
          // Convert Firestore map to ListingModel
          return ListingModel(
            fId: data['Fid'] as String? ?? '',
            id: data['id'] as String? ?? '',
            title: data['title'] as String? ?? '',
            description: data['description'] as String? ?? '',
            category: ListingCategory.values.firstWhere(
              (c) => c.name == data['category'],
              orElse: () => ListingCategory.jobs,
            ),
            location: data['location'] as String? ?? '',
            price: data['price'] != null
                ? (data['price'] as num).toDouble()
                : null,
            contactInfo: data['contactInfo'] as String? ?? '',
            creatorId: data['creatorId'] as String? ?? '',
            creatorName: data['creatorName'] as String? ?? '',
            status: ListingStatus.values.firstWhere(
              (s) => s.name == data['status'],
              orElse: () => ListingStatus.pending,
            ),
            createdAt: data['createdAt'] != null
                ? DateTime.parse(data['createdAt'] as String)
                : DateTime.now(),
            updatedAt: data['updatedAt'] != null
                ? DateTime.parse(data['updatedAt'] as String)
                : DateTime.now(),
          );
        }).toList();

        // Save to local cache
        await _saveListings();
      }
    } catch (e) {
      debugPrint('Error fetching from Firebase: $e');
      rethrow;
    }
  }

  /// Create a new listing - adds to Firebase and updates local cache
  Future<bool> createListing({
    required String title,
    required String description,
    required ListingCategory category,
    required String location,
    double? price,
    required String contactInfo,
    required String creatorId,
    required String creatorName,
  }) async {
    try {
      final now = DateTime.now();
      var newListing = ListingModel(
        fId: '', // Will be set by Firebase
        id: const Uuid().v4(),
        title: title,
        description: description,
        category: category,
        location: location,
        price: price,
        contactInfo: contactInfo,
        creatorId: creatorId,
        creatorName: creatorName,
        status: ListingStatus.pending,
        createdAt: now,
        updatedAt: now,
      );

      // Add to Firebase
      String? fId;
      try {
        fId = await FirestoreService.createCategory(newListing.toJson());
      } catch (e) {
        debugPrint('Failed to create listing in Firebase: $e');
        // Continue with local storage if Firebase fails
      }

      // Update fId if Firebase returned one
      if (fId != null) {
        newListing = newListing.copyWith(fId: fId);
      }

      // Add to local list and cache
      _listings.add(newListing);
      await _saveListings();

      // Notify admin about new listing
      final notificationService = NotificationService();
      await notificationService.notifyAdminNewListing(
        listing: newListing,
        creatorName: creatorName,
      );

      return true;
    } catch (e) {
      debugPrint('Failed to create listing: $e');
      return false;
    }
  }

  /// Update listing status - updates Firebase and local cache
  Future<bool> updateListingStatus(
      String listingId, ListingStatus status) async {
    try {
      final index = _listings.indexWhere((l) => l.fId == listingId);
      if (index == -1) return false;

      final currentListing = _listings[index];
      final updatedListing = currentListing.copyWith(
        status: status,
        updatedAt: DateTime.now(),
      );

      // Update in Firebase
      try {
        await FirestoreService.updateCategory(listingId, {
          'status': status.name,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('Failed to update listing in Firebase: $e');
        return false;
      }

      // Update local list
      _listings[index] = updatedListing;
      await _saveListings();

      // Send notifications based on status
      final notificationService = NotificationService();
      
      // Get user info for notification
      final userData = await FirestoreService.getUser(updatedListing.creatorId);
      final userToken = userData?['fcmToken'] as String?;

      if (status == ListingStatus.approved) {
        // Notify the user that their listing was approved
        await notificationService.notifyUserListingApproved(
          listing: updatedListing,
          userToken: userToken ?? '',
        );
        
        // Notify all users about the new approved listing
        await notificationService.notifyAllUsersNewPost(
          listing: updatedListing,
        );
      } else if (status == ListingStatus.rejected) {
        // Notify the user that their listing was rejected
        await notificationService.notifyUserListingRejected(
          listing: updatedListing,
          userToken: userToken ?? '',
        );
      }

      return true;
    } catch (e) {
      debugPrint('Failed to update listing status: $e');
      return false;
    }
  }

  /// Delete a listing - removes from Firebase and local cache
  Future<bool> deleteListing(String listingId) async {
    try {
      // Delete from Firebase
      try {
        await FirestoreService.deleteCategory(listingId);
      } catch (e) {
        debugPrint('Failed to delete listing from Firebase: $e');
      }

      // Remove from local list
      _listings.removeWhere((l) => l.id == listingId);
      await _saveListings();
      return true;
    } catch (e) {
      debugPrint('Failed to delete listing: $e');
      return false;
    }
  }

  /// Filter listings by category
  List<ListingModel> filterByCategory(ListingCategory? category) {
    if (category == null) return approvedListings;
    return approvedListings.where((l) => l.category == category).toList();
  }

  /// Search listings by query
  List<ListingModel> searchListings(String query) {
    final lowercaseQuery = query.toLowerCase();
    return approvedListings
        .where((l) =>
            l.title.toLowerCase().contains(lowercaseQuery) ||
            l.description.toLowerCase().contains(lowercaseQuery) ||
            l.location.toLowerCase().contains(lowercaseQuery))
        .toList();
  }

  /// Unified local query helper used by the Feed
  List<ListingModel> queryListings({
    String query = '',
    ListingCategory? category,
    double? minPrice,
    double? maxPrice,
    DateTime? postedAfter,
  }) {
    Iterable<ListingModel> results = approvedListings;

    if (category != null) {
      results = results.where((l) => l.category == category);
    }

    final trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty) {
      final lowercaseQuery = trimmedQuery.toLowerCase();
      results = results.where((l) =>
          l.title.toLowerCase().contains(lowercaseQuery) ||
          l.description.toLowerCase().contains(lowercaseQuery) ||
          l.location.toLowerCase().contains(lowercaseQuery));
    }

    final hasPriceFilter = minPrice != null || maxPrice != null;
    if (hasPriceFilter) {
      results = results.where((l) {
        final p = l.price;
        if (p == null) return false;
        if (minPrice != null && p < minPrice) return false;
        if (maxPrice != null && p > maxPrice) return false;
        return true;
      });
    }

    if (postedAfter != null) {
      results = results.where((l) => !l.createdAt.isBefore(postedAfter));
    }

    final list = results.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Save listings to SharedPreferences cache
  Future<void> _saveListings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.listingsKey,
        json.encode(_listings.map((e) => e.toJson()).toList()),
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to save listings: $e');
    }
  }

  // ==================== Category CRUD with Firebase ====================

  /// Load all categories from Firebase and cache
  Future<List<ListingCategory>> loadCategories() async {
    try {
      final categoriesData = await FirestoreService.getAllCategories();

      // Cache the categories
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.cachedCategories,
        json.encode(categoriesData),
      );

      return ListingCategory.values; // Return all predefined categories
    } catch (e) {
      debugPrint('Failed to load categories: $e');
      // Try to load from cache
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(AppConstants.cachedCategories);
      if (cached != null) {
        debugPrint('Loaded categories from cache');
      }
      return ListingCategory.values;
    }
  }

  /// Add a new category (for future use if dynamic categories are needed)
  Future<bool> addCategory(ListingCategory category) async {
    try {
      await FirestoreService.createCategory({
        'name': category.name,
        'displayName': category.displayName,
        'emoji': category.emoji,
      });
      await loadCategories(); // Refresh cache
      return true;
    } catch (e) {
      debugPrint('Failed to add category: $e');
      return false;
    }
  }

  /// Update a category
  Future<bool> updateCategory(String id, Map<String, dynamic> data) async {
    try {
      final result = await FirestoreService.updateCategory(id, data);
      await loadCategories(); // Refresh cache
      return result;
    } catch (e) {
      debugPrint('Failed to update category: $e');
      return false;
    }
  }

  /// Delete a category
  Future<bool> deleteCategory(String id) async {
    try {
      final result = await FirestoreService.deleteCategory(id);
      await loadCategories(); // Refresh cache
      return result;
    } catch (e) {
      debugPrint('Failed to delete category: $e');
      return false;
    }
  }
}
