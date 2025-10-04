#!/bin/bash

# cron_demo.sh - Démonstration complète de l'automatisation cron
# Montre comment utiliser les scripts d'automatisation cron

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo "🎭 Démonstration de l'Automatisation Cron"
echo "========================================"

# Vérifier les prérequis
if [[ ! -f "$SCRIPT_DIR/cron_manager.sh" ]]; then
    echo "❌ cron_manager.sh manquant"
    exit 1
fi

# Fonction de démonstration
demo() {
    local step="$1"
    local description="$2"
    local command="$3"

    echo
    echo "📋 Étape $step: $description"
    echo "Commande: $command"
    echo "----------------------------------------"

    if eval "$command"; then
        echo "✅ Étape $step réussie"
    else
        echo "❌ Étape $step échouée"
        exit 1
    fi
}

# Étape 1: Vérification des prérequis
demo "1" "Vérification des prérequis" "
    echo 'Vérification des scripts disponibles:'
    ls -la scripts/*.sh
    echo 'Vérification des permissions:'
    ls -l scripts/cron_manager.sh
"

# Étape 2: Test de base
demo "2" "Test de base du gestionnaire cron" "
    chmod +x scripts/cron_manager.sh
    ./scripts/cron_manager.sh --help
"

# Étape 3: Création d'environnement de test
demo "3" "Création d'environnement de test" "
    mkdir -p /tmp/cron-demo/{test-dir,backups}
    echo 'Création de fichiers de test...'
    touch /tmp/cron-demo/test-dir/old_file.log
    touch -d '30 days ago' /tmp/cron-demo/test-dir/old_file.log
    ls -la /tmp/cron-demo/test-dir/
"

# Étape 4: Test des scripts individuels
demo "4" "Test des scripts de gestion de fichiers" "
    echo 'Test du nettoyeur temporaire:'
    sudo ./scripts/temp_cleaner.sh --dry-run --verbose /tmp/cron-demo/test-dir

    echo 'Test de l'organisateur:'
    mkdir -p /tmp/cron-demo/test-dir/Downloads
    touch /tmp/cron-demo/test-dir/Downloads/photo.jpg
    sudo ./scripts/file_organizer.sh --dry-run /tmp/cron-demo/test-dir/Downloads
"

# Étape 5: Test du gestionnaire cron
demo "5" "Test du gestionnaire cron" "
    echo 'Test du gestionnaire cron:'
    sudo ./scripts/cron_manager.sh --help

    echo 'Test de sauvegarde:'
    sudo ./scripts/cron_manager.sh backup /tmp/cron-demo/backups/
    ls -la /tmp/cron-demo/backups/
"

# Étape 6: Installation simulée
demo "6" "Installation simulée (sans modifier le système)" "
    echo 'Test d installation (mode vérification uniquement):'
    sudo ./scripts/cron_manager.sh status
"

# Étape 7: Démonstration des logs
demo "7" "Démonstration des logs" "
    echo 'Structure des logs après exécution:'
    sudo ./scripts/cron_manager.sh logs --summary 2>/dev/null || echo 'Aucun log (normal pour une démo)'
"

# Étape 8: Nettoyage
demo "8" "Nettoyage de l environnement de test" "
    echo 'Nettoyage des fichiers de test...'
    rm -rf /tmp/cron-demo
    echo 'Environnement de test nettoyé'
"

echo
echo "🎉 Démonstration terminée avec succès!"
echo
echo "📚 Prochaines étapes recommandées:"
echo "1. Exécuter: sudo ./examples/cron_setup.sh setup"
echo "2. Vérifier: sudo ./scripts/cron_manager.sh status"
echo "3. Surveiller: sudo ./scripts/cron_manager.sh logs"
echo
echo "🔗 Documentation complète: docs/cron_automation.md"
