
#!/usr/bin/env python3

import json
import subprocess
import sys
from pathlib import Path

# Chemin du projet Gabon_AI
PROJECT_DIR = (
    Path.home()
    / "Documents"
    / "Abdou"
    / "gabonai"
    / "gabon-ai-api"
)

WRANGLER_CONFIG = {
    "$schema": "node_modules/wrangler/config-schema.json",
    "name": "gabon-ai-api",
    "main": "src/index.ts",
    "compatibility_date": "2026-11-28",
    "observability": {
        "enabled": True
    }
}

INDEX_TS = """import { Hono } from 'hono';

const app = new Hono();

app.get('/health', (c) => {
  return c.json({
    status: 'ok',
    service: 'Gabon_AI API',
    environment: 'development',
    timestamp: new Date().toISOString()
  });
});

export default app;
"""


def run(command):
    print(f"\n$ {' '.join(command)}")
    subprocess.run(command, cwd=PROJECT_DIR, check=True)


def main():
    print("=" * 55)
    print(" INITIALISATION DU BACKEND GABON_AI")
    print("=" * 55)

    # 1. Vérifier le projet
    package_file = PROJECT_DIR / "package.json"

    if not package_file.exists():
        print(f"ERREUR : package.json introuvable dans {PROJECT_DIR}")
        sys.exit(1)

    with package_file.open("r", encoding="utf-8") as file:
        package = json.load(file)

    if package.get("name") != "gabon-ai-api":
        print("ERREUR : ce dossier ne correspond pas à gabon-ai-api.")
        sys.exit(1)

    # 2. Prévenir tout écrasement de fichiers existants
    index_file = PROJECT_DIR / "src" / "index.ts"
    config_file = PROJECT_DIR / "wrangler.jsonc"

    for file in (index_file, config_file):
        if file.exists():
            print(f"ERREUR : {file} existe déjà.")
            print("Aucun fichier existant n'a été écrasé.")
            sys.exit(1)

    # 3. Créer les dossiers
    print("\n[1/6] Création de l'architecture...")

    for folder in (
        "src/routes",
        "src/middleware",
        "src/services"
    ):
        (PROJECT_DIR / folder).mkdir(parents=True, exist_ok=True)
        print(f"  OK : {folder}")

    # 4. Générer la configuration Wrangler
    print("\n[2/6] Configuration Cloudflare...")

    with config_file.open("w", encoding="utf-8") as file:
        json.dump(WRANGLER_CONFIG, file, indent=2)
        file.write("\n")

    print("  OK : wrangler.jsonc")

    # 5. Créer le point d'entrée Hono
    print("\n[3/6] Création du point d'entrée...")

    index_file.parent.mkdir(parents=True, exist_ok=True)
    index_file.write_text(INDEX_TS, encoding="utf-8")

    print("  OK : src/index.ts")

    # 6. Installer TypeScript
    print("\n[4/6] Installation de TypeScript...")

    run([
        "npm",
        "install",
        "--save-dev",
        "typescript"
    ])

    # 7. Configurer les scripts npm
    print("\n[5/6] Configuration des commandes npm...")

    with package_file.open("r", encoding="utf-8") as file:
        package = json.load(file)

    scripts = package.setdefault("scripts", {})

    scripts.update({
        "dev": "wrangler dev",
        "deploy": "wrangler deploy",
        "types": "wrangler types"
    })

    with package_file.open("w", encoding="utf-8") as file:
        json.dump(package, file, indent=2)
        file.write("\n")

    print("  OK : scripts npm configurés")

    # 8. Résultat
    print("\n[6/6] Vérification des fichiers...")

    print("\nStructure du projet :")

    for path in sorted(PROJECT_DIR.rglob("*")):
        if "node_modules" in path.parts:
            continue

        relative = path.relative_to(PROJECT_DIR)
        prefix = "[DIR] " if path.is_dir() else "[FILE] "
        print(f"  {prefix}{relative}")

    print("\n" + "=" * 55)
    print(" INITIALISATION TERMINÉE AVEC SUCCÈS")
    print("=" * 55)

    print("\nCommandes disponibles :")
    print("  npm run dev      : démarrer le serveur local")
    print("  npm run deploy   : déployer sur Cloudflare")
    print("  npm run types    : générer les types Cloudflare")

    print("\nATTENTION : aucun déploiement n'a été effectué.")


if __name__ == "__main__":
    main()
