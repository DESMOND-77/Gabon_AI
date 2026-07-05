import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:gabonai/data/models/listing_model.dart';
import 'package:gabonai/services/api/firebase/firebase_service.dart';
import 'package:gabonai/core/constants/app_constants.dart';

class ListingService extends ChangeNotifier {
  List<ListingModel> _listings = [];
  bool _isLoading = false;
  bool _isFromCache = false;
  StreamSubscription<List<Map<String, dynamic>>>? _listingsSubscription;

  List<ListingModel> get listings => _listings;
  bool get isLoading => _isLoading;
  bool get isFromCache => _isFromCache;

  List<ListingModel> get approvedListings =>
      _listings.where((l) => l.status == ListingStatus.approved).toList();

  List<ListingModel> get pendingListings =>
      _listings.where((l) => l.status == ListingStatus.pending).toList();

  List<ListingModel> getUserListings(String userId) =>
      _listings.where((l) => l.creatorId == userId).toList();

  @override
  void dispose() {
    _listingsSubscription?.cancel();
    super.dispose();
  }

  /// Lance le chargement : affiche le cache immédiatement puis abonne au
  /// stream Firestore pour des mises à jour en temps réel.
  Future<void> loadListings() async {
    _isLoading = true;
    notifyListeners();

    // 1. Cache d'abord pour un affichage instantané.
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(AppConstants.listingsKey);
      if (raw != null) {
        _listings = (json.decode(raw) as List)
            .map((e) => ListingModel.fromJson(e))
            .toList();
        _isFromCache = true;
        _isLoading = false;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Cache listings: $e');
    }

    // 2. Stream Firestore — toute modification (approbation, rejet, etc.)
    //    met à jour le UI automatiquement, sans besoin de rafraîchir.
    _listingsSubscription?.cancel();
    _listingsSubscription = FirestoreService.getCategoryStream().listen(
      (data) {
        _listings = data.map(_mapToListing).toList();
        _isFromCache = false;
        _isLoading = false;
        _saveListings();
        notifyListeners();
      },
      onError: (e) {
        debugPrint('Firestore stream erreur: $e');
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  ListingModel _mapToListing(Map<String, dynamic> data) {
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
      price: data['price'] != null ? (data['price'] as num).toDouble() : null,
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
  }

  /// Crée une annonce. Le statut démarre toujours à "pending".
  /// La notification vers les admins est déclenchée par la Cloud Function
  /// onNewListing — pas depuis le client.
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
        fId: '',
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

      String? fId;
      try {
        fId = await FirestoreService.createCategory(newListing.toJson());
      } catch (e) {
        debugPrint('Firebase createCategory: $e');
      }

      if (fId != null) {
        newListing = newListing.copyWith(fId: fId);
      }

      // Le stream Firestore mettra à jour _listings automatiquement.
      // On l'ajoute aussi localement pour un retour visuel immédiat.
      _listings.add(newListing);
      await _saveListings();
      notifyListeners();

      return true;
    } catch (e) {
      debugPrint('createListing: $e');
      return false;
    }
  }

  /// Met à jour le statut d'une annonce (approbation ou rejet).
  /// Les notifications push sont entièrement gérées par les Cloud Functions
  /// onListingStatusUpdate — aucune notification locale ici.
  Future<bool> updateListingStatus(
      String listingId, ListingStatus status) async {
    try {
      final index = _listings.indexWhere((l) => l.fId == listingId);
      if (index == -1) return false;

      // Mise à jour dans Firestore → déclenche le stream + Cloud Function.
      try {
        await FirestoreService.updateCategory(listingId, {
          'status': status.name,
          'updatedAt': DateTime.now().toIso8601String(),
        });
      } catch (e) {
        debugPrint('Firebase updateCategory: $e');
        return false;
      }

      // Le stream Firestore synchronisera _listings automatiquement.
      return true;
    } catch (e) {
      debugPrint('updateListingStatus: $e');
      return false;
    }
  }

  /// Supprime une annonce.
  ///
  /// La suppression doit d'abord réussir côté Firestore (les règles
  /// n'autorisent que le créateur ou un admin). En cas d'échec (ex.
  /// permission refusée), on ne touche pas au cache local et on retourne
  /// false — sinon l'annonce réapparaîtrait au prochain snapshot du stream.
  Future<bool> deleteListing(String listingId) async {
    try {
      await FirestoreService.deleteCategory(listingId);
      _listings.removeWhere((l) => l.fId == listingId);
      await _saveListings();
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('deleteListing: $e');
      return false;
    }
  }

  List<ListingModel> filterByCategory(ListingCategory? category) {
    if (category == null) return approvedListings;
    return approvedListings.where((l) => l.category == category).toList();
  }

  List<ListingModel> searchListings(String query) {
    final q = query.toLowerCase();
    return approvedListings
        .where((l) =>
            l.title.toLowerCase().contains(q) ||
            l.description.toLowerCase().contains(q) ||
            l.location.toLowerCase().contains(q))
        .toList();
  }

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

    final trimmed = query.trim();
    if (trimmed.isNotEmpty) {
      final q = trimmed.toLowerCase();
      results = results.where((l) =>
          l.title.toLowerCase().contains(q) ||
          l.description.toLowerCase().contains(q) ||
          l.location.toLowerCase().contains(q));
    }

    if (minPrice != null || maxPrice != null) {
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

    final list = results.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> _saveListings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConstants.listingsKey,
        json.encode(_listings.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('_saveListings: $e');
    }
  }

  // ── Méthodes de catégorie (garder pour compatibilité) ──────────────────────

  Future<List<ListingCategory>> loadCategories() async {
    return ListingCategory.values;
  }

  Future<bool> addCategory(ListingCategory category) async {
    try {
      await FirestoreService.createCategory({
        'name': category.name,
        'displayName': category.displayName,
        'emoji': category.emoji,
      });
      return true;
    } catch (e) {
      debugPrint('addCategory: $e');
      return false;
    }
  }

  Future<bool> updateCategory(String id, Map<String, dynamic> data) async {
    try {
      return await FirestoreService.updateCategory(id, data);
    } catch (e) {
      debugPrint('updateCategory: $e');
      return false;
    }
  }

  Future<bool> deleteCategory(String id) async {
    try {
      return await FirestoreService.deleteCategory(id);
    } catch (e) {
      debugPrint('deleteCategory: $e');
      return false;
    }
  }
}
