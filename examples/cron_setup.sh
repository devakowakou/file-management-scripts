#!/bin/bash

# cron_setup.sh - Configuration automatique complète des tâches cron
# Script d'exemple pour automatiser complètement la configuration cron

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Fonction de journalisation
log() {
    echo -e "$(date '+%Y-%m-%d %H:%M:%S') [INFO] $*"
}

# Vérifier les prérequis
check_requirements() {
    log "Vérification des prérequis..."

    # Vérifier que cron_manager.sh existe
    if [[ ! -f "$SCRIPT_DIR/cron_manager.sh" ]]; then
        echo "❌ cron_manager.sh manquant"
        exit 1
    fi

    # Rendre les scripts exécutables
    chmod +x "$SCRIPT_DIR"/*.sh

    log "✅ Prérequis vérifiés"
}

# Configuration complète
setup_cron() {
    log "🚀 Configuration complète des tâches cron..."

    # 1. Installer les tâches cron par défaut
    log "Installation des tâches cron..."
    sudo "$SCRIPT_DIR/cron_manager.sh" install

    # 2. Vérifier l'installation
    log "Vérification de l'installation..."
    "$SCRIPT_DIR/cron_manager.sh" status

    # 3. Tester la configuration
    log "Test de la configuration..."
    sudo "$SCRIPT_DIR/cron_manager.sh" test

    # 4. Créer une sauvegarde
    log "Création d'une sauvegarde..."
    "$SCRIPT_DIR/cron_manager.sh" backup

    log "🎉 Configuration cron terminée avec succès!"
}

# Configuration personnalisée
setup_custom_cron() {
    local user="${1:-$USER}"

    log "⚙️ Configuration personnalisée pour l'utilisateur $user..."

    # Créer un fichier cron personnalisé
    local custom_cron="/tmp/custom_cron_$(date +%s)"

    cat > "$custom_cron" << EOF
# Configuration cron personnalisée - Générée automatiquement

# Nettoyage quotidien (personnalisé)
30 1 * * * $user cd $PROJECT_ROOT && ./scripts/temp_cleaner.sh --quiet --log-dir /var/log/file-management-scripts

# Organisation quotidienne des téléchargements
0 2 * * * $user cd $PROJECT_ROOT && ./scripts/file_organizer.sh --quiet --create-dirs ~/Downloads

# Recherche de doublons hebdomadaire
0 3 * * 1 $user cd $PROJECT_ROOT && ./scripts/duplicate_finder.sh --quiet --method size ~/

# Compression mensuelle
0 4 1 * * $user cd $PROJECT_ROOT && ./scripts/old_file_compressor.sh --quiet --days 30 ~/

# Rapport quotidien
0 8 * * * $user cd $PROJECT_ROOT && echo "Rapport quotidien - $(date)" >> /var/log/file-management-scripts/daily_report.log
EOF

    # Installer la configuration personnalisée
    sudo "$SCRIPT_DIR/cron_manager.sh" restore "$custom_cron"

    # Nettoyer le fichier temporaire
    rm -f "$custom_cron"

    log "✅ Configuration personnalisée installée"
}

# Afficher le statut actuel
show_current_setup() {
    log "📊 Configuration cron actuelle:"

    echo "----------------------------------------"
    "$SCRIPT_DIR/cron_manager.sh" status
    echo "----------------------------------------"

    echo
    log "📋 Liste des tâches cron:"
    "$SCRIPT_DIR/cron_manager.sh" list

    echo
    log "📈 Rapport des logs:"
    "$SCRIPT_DIR/cron_manager.sh" logs --summary
}

# Menu interactif
interactive_setup() {
    echo "🤖 Assistant de Configuration Cron Automatique"
    echo "=============================================="

    echo "Que souhaitez-vous faire?"
    echo "1) Installation automatique complète"
    echo "2) Configuration personnalisée"
    echo "3) Afficher la configuration actuelle"
    echo "4) Tester la configuration"
    echo "5) Désactiver temporairement"
    echo "6) Réactiver"
    echo "7) Quitter"

    read -p "Votre choix (1-7): " choice

    case $choice in
        1)
            check_requirements
            setup_cron
            ;;
        2)
            read -p "Nom d'utilisateur pour la configuration personnalisée (défaut: $USER): " custom_user
            check_requirements
            setup_custom_cron "${custom_user:-$USER}"
            ;;
        3)
            show_current_setup
            ;;
        4)
            "$SCRIPT_DIR/cron_manager.sh" test
            ;;
        5)
            sudo "$SCRIPT_DIR/cron_manager.sh" disable
            log "🔕 Tâches cron désactivées temporairement"
            ;;
        6)
            sudo "$SCRIPT_DIR/cron_manager.sh" enable
            log "🔊 Tâches cron réactivées"
            ;;
        7)
            log "👋 Au revoir!"
            exit 0
            ;;
        *)
            echo "❌ Choix invalide"
            exit 1
            ;;
    esac
}

# Analyse des arguments
case "${1:-interactive}" in
    interactive)
        interactive_setup
        ;;
    setup)
        check_requirements
        setup_cron
        ;;
    custom)
        check_requirements
        setup_custom_cron "${2:-$USER}"
        ;;
    status)
        show_current_setup
        ;;
    test)
        "$SCRIPT_DIR/cron_manager.sh" test
        ;;
    disable)
        sudo "$SCRIPT_DIR/cron_manager.sh" disable
        ;;
    enable)
        sudo "$SCRIPT_DIR/cron_manager.sh" enable
        ;;
    help|--help|-h)
        echo "Configuration Cron Automatique pour File Management Scripts"
        echo
        echo "USAGE:"
        echo "  $0 [COMMAND]"
        echo
        echo "COMMANDES:"
        echo "  interactive    Mode interactif (par défaut)"
        echo "  setup          Installation automatique complète"
        echo "  custom [USER]  Configuration personnalisée pour un utilisateur"
        echo "  status         Afficher la configuration actuelle"
        echo "  test           Tester la configuration"
        echo "  disable        Désactiver temporairement les tâches"
        echo "  enable         Réactiver les tâches"
        echo "  help           Afficher cette aide"
        echo
        echo "EXEMPLES:"
        echo "  $0 setup              # Installation complète"
        echo "  $0 custom monuser     # Configuration pour 'monuser'"
        echo "  sudo $0 disable       # Désactiver temporairement"
        ;;
    *)
        echo "❌ Commande inconnue: $1"
        echo "Utilisez '$0 help' pour voir l'aide"
        exit 1
        ;;
esac

log "✅ Opération terminée"
