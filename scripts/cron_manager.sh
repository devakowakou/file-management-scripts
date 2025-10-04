#!/bin/bash

# cron_manager.sh - Gestionnaire automatique des tâches Cron pour File Management Scripts
# Automatise l'installation, la configuration et la surveillance des tâches cron

set -euo pipefail

# Configuration par défaut
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CRON_USER="${SUDO_USER:-$USER}"
LOG_DIR="/var/log/file-management-scripts"
CRON_DIR="/etc/cron.d"
CRON_FILE="$CRON_DIR/file-management-scripts"

# Couleurs pour l'affichage
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction de journalisation
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    echo -e "${timestamp} [$level] $message"

    # Écrire dans le fichier de log si possible
    if [[ -w "$LOG_DIR" ]]; then
        echo -e "${timestamp} [$level] $message" >> "$LOG_DIR/cron_manager.log"
    fi
}

# Fonction d'aide
show_help() {
    cat << EOF
Gestionnaire Cron pour File Management Scripts

USAGE:
    $0 [OPTIONS] COMMAND

COMMANDES:
    install         Installer les tâches cron par défaut
    uninstall       Supprimer toutes les tâches cron du projet
    status          Afficher l'état des tâches cron
    list            Lister les tâches cron configurées
    enable          Activer les tâches cron
    disable         Désactiver temporairement les tâches cron
    test            Tester la configuration cron
    logs            Afficher les logs récents des tâches cron
    backup          Sauvegarder la configuration cron actuelle
    restore         Restaurer la configuration cron depuis une sauvegarde

OPTIONS:
    -u, --user USER     Utilisateur pour les tâches cron (défaut: utilisateur actuel)
    -f, --file FILE     Fichier cron personnalisé
    -q, --quiet         Mode silencieux
    -v, --verbose       Mode verbeux
    -h, --help          Afficher cette aide

EXEMPLES:
    $0 install                    # Installer les tâches cron par défaut
    $0 status                     # Vérifier l'état des tâches
    $0 disable --user admin       # Désactiver pour l'utilisateur admin
    $0 logs --verbose             # Voir les logs détaillés

EOF
}

# Vérifier les prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."

    # Vérifier si l'utilisateur peut utiliser sudo pour cron
    if ! sudo -n true 2>/dev/null; then
        log "ERROR" "Sudo est requis pour gérer les tâches cron système"
        log "INFO" "Utilisez: sudo $0 $*"
        exit 1
    fi

    # Vérifier si les scripts existent
    local required_scripts=("temp_cleaner.sh" "file_organizer.sh" "duplicate_finder.sh" "old_file_compressor.sh")
    for script in "${required_scripts[@]}"; do
        if [[ ! -f "$SCRIPT_DIR/$script" ]]; then
            log "ERROR" "Script manquant: $SCRIPT_DIR/$script"
            exit 1
        fi
    done

    # Créer le répertoire de logs s'il n'existe pas
    sudo mkdir -p "$LOG_DIR"
    sudo chown "$CRON_USER:$(id -gn "$CRON_USER")" "$LOG_DIR"

    log "SUCCESS" "Prérequis vérifiés"
}

# Installer les tâches cron par défaut
install_cron() {
    log "INFO" "Installation des tâches cron par défaut..."

    # Créer le fichier cron
    sudo tee "$CRON_FILE" > /dev/null << EOF
# File Management Scripts - Tâches Cron Automatiques
# Généré automatiquement par cron_manager.sh
# Ne pas modifier manuellement - utiliser cron_manager.sh

# Nettoyage quotidien des fichiers temporaires (2h du matin)
0 2 * * * $CRON_USER cd $PROJECT_ROOT && ./scripts/temp_cleaner.sh --quiet --log-dir $LOG_DIR

# Organisation hebdomadaire des téléchargements (dimanche 3h)
0 3 * * 0 $CRON_USER cd $PROJECT_ROOT && ./scripts/file_organizer.sh --quiet --create-dirs ~/Downloads ~/Documents

# Recherche mensuelle de doublons (1er du mois à 4h)
0 4 1 * * $CRON_USER cd $PROJECT_ROOT && ./scripts/duplicate_finder.sh --quiet --method hash --max-depth 3 ~/

# Compression trimestrielle des anciens fichiers (1er janvier, avril, juillet, octobre à 5h)
0 5 1 1,4,7,10 * $CRON_USER cd $PROJECT_ROOT && ./scripts/old_file_compressor.sh --quiet --days 90 --remove-original ~/

# Nettoyage hebdomadaire complet (dimanche 6h)
0 6 * * 0 $CRON_USER cd $PROJECT_ROOT && ./examples/weekly_cleanup.sh --quiet --report-only

# Vérification quotidienne de l'espace disque (7h)
0 7 * * * $CRON_USER cd $PROJECT_ROOT && echo "Espace disque:" >> $LOG_DIR/daily_space_check.log && df -h >> $LOG_DIR/daily_space_check.log

# Rapport mensuel (1er du mois à 8h)
0 8 1 * * $CRON_USER cd $PROJECT_ROOT && $PROJECT_ROOT/scripts/cron_manager.sh logs --summary > $LOG_DIR/monthly_report_$(date +\%Y\%m).txt
EOF

    # Définir les permissions correctes
    sudo chown root:root "$CRON_FILE"
    sudo chmod 644 "$CRON_FILE"

    # Recharger la configuration cron
    sudo systemctl reload cron 2>/dev/null || sudo service cron reload 2>/dev/null || true

    log "SUCCESS" "Tâches cron installées dans $CRON_FILE"
    log "INFO" "Configuration rechargée"
}

# Désinstaller les tâches cron
uninstall_cron() {
    log "INFO" "Désinstallation des tâches cron..."

    if [[ -f "$CRON_FILE" ]]; then
        sudo rm -f "$CRON_FILE"
        sudo systemctl reload cron 2>/dev/null || sudo service cron reload 2>/dev/null || true
        log "SUCCESS" "Tâches cron supprimées"
    else
        log "WARNING" "Aucun fichier cron trouvé à supprimer"
    fi
}

# Afficher le statut des tâches cron
show_status() {
    log "INFO" "État des tâches cron pour $CRON_USER"

    # Vérifier si le fichier cron existe
    if [[ -f "$CRON_FILE" ]]; then
        echo -e "${GREEN}✓${NC} Fichier cron présent: $CRON_FILE"
        echo
        echo "Tâches configurées:"
        echo "----------------------------------------"
        cat "$CRON_FILE"
        echo "----------------------------------------"
    else
        echo -e "${RED}✗${NC} Aucun fichier cron trouvé"
        return 1
    fi

    # Vérifier le statut du service cron
    if systemctl is-active --quiet cron 2>/dev/null || service cron status >/dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} Service cron actif"
    else
        echo -e "${RED}✗${NC} Service cron inactif"
    fi

    # Afficher les tâches cron de l'utilisateur
    echo
    echo "Tâches cron de l'utilisateur $CRON_USER:"
    crontab -l 2>/dev/null | grep -E "(file-management-scripts|temp_cleaner|file_organizer|duplicate_finder|old_file_compressor)" || echo "Aucune tâche cron personnelle trouvée"
}

# Lister les tâches cron
list_cron() {
    log "INFO" "Liste des tâches cron du projet"

    echo "Fichier système ($CRON_FILE):"
    if [[ -f "$CRON_FILE" ]]; then
        grep -v "^#" "$CRON_FILE" | nl
    else
        echo "Aucun fichier système"
    fi

    echo
    echo "Crontab utilisateur ($CRON_USER):"
    crontab -l 2>/dev/null | grep -E "(file-management-scripts|temp_cleaner|file_organizer|duplicate_finder|old_file_compressor)" | nl || echo "Aucune tâche utilisateur"
}

# Activer/Désactiver les tâches cron
toggle_cron() {
    local action="$1"

    if [[ ! -f "$CRON_FILE" ]]; then
        log "ERROR" "Aucun fichier cron trouvé"
        exit 1
    fi

    case "$action" in
        enable)
            # S'assurer que le fichier est actif
            sudo chmod 644 "$CRON_FILE"
            sudo systemctl reload cron 2>/dev/null || sudo service cron reload 2>/dev/null || true
            log "SUCCESS" "Tâches cron activées"
            ;;
        disable)
            # Désactiver temporairement en changeant les permissions
            sudo chmod 600 "$CRON_FILE"
            sudo systemctl reload cron 2>/dev/null || sudo service cron reload 2>/dev/null || true
            log "SUCCESS" "Tâches cron désactivées temporairement"
            ;;
    esac
}

# Tester la configuration cron
test_cron() {
    log "INFO" "Test de la configuration cron..."

    # Créer un répertoire de test
    local test_dir="/tmp/cron-test-$(date +%s)"
    mkdir -p "$test_dir"

    # Créer des fichiers de test
    touch "$test_dir/test_old.log"
    touch -d '30 days ago' "$test_dir/test_old.log"

    log "INFO" "Test du nettoyeur temporaire..."
    cd "$PROJECT_ROOT"
    sudo -u "$CRON_USER" ./scripts/temp_cleaner.sh --dry-run --verbose "$test_dir" 2>&1 | head -10

    log "INFO" "Test de l'organisateur..."
    mkdir -p "$test_dir/Downloads"
    touch "$test_dir/Downloads/test.jpg"
    sudo -u "$CRON_USER" ./scripts/file_organizer.sh --dry-run "$test_dir/Downloads" 2>&1 | head -10

    # Nettoyer
    rm -rf "$test_dir"

    log "SUCCESS" "Tests cron terminés"
}

# Afficher les logs
show_logs() {
    local summary="${1:-false}"

    if [[ "$summary" == "true" ]]; then
        echo "📊 Rapport résumé des logs cron"
        echo "====================================="

        # Compter les exécutions réussies/échouées
        local success_count=$(grep -c "SUCCESS" "$LOG_DIR"/*.log 2>/dev/null || true)
        local error_count=$(grep -c "ERROR" "$LOG_DIR"/*.log 2>/dev/null || true)

        echo "Exécutions réussies: $success_count"
        echo "Erreurs: $error_count"

        # Afficher les dernières entrées
        echo
        echo "Dernières exécutions:"
        tail -5 "$LOG_DIR"/*.log 2>/dev/null | head -10 || echo "Aucun log trouvé"

    else
        echo "📋 Logs détaillés des tâches cron"
        echo "==================================="

        # Afficher les derniers logs
        for log_file in "$LOG_DIR"/*.log; do
            if [[ -f "$log_file" ]]; then
                echo
                echo "📄 $(basename "$log_file"):"
                tail -20 "$log_file"
            fi
        done
    fi
}

# Sauvegarder la configuration cron
backup_cron() {
    local backup_dir="${1:-$PROJECT_ROOT/backups}"
    local timestamp=$(date +%Y%m%d_%H%M%S)

    mkdir -p "$backup_dir"

    if [[ -f "$CRON_FILE" ]]; then
        cp "$CRON_FILE" "$backup_dir/cron_backup_$timestamp"
        log "SUCCESS" "Configuration cron sauvegardée dans $backup_dir/cron_backup_$timestamp"
    fi

    # Sauvegarder aussi la crontab utilisateur
    crontab -l > "$backup_dir/crontab_user_$timestamp" 2>/dev/null || true
    log "SUCCESS" "Crontab utilisateur sauvegardée"
}

# Restaurer la configuration cron
restore_cron() {
    local backup_file="$1"

    if [[ ! -f "$backup_file" ]]; then
        log "ERROR" "Fichier de sauvegarde non trouvé: $backup_file"
        exit 1
    fi

    log "INFO" "Restauration depuis $backup_file..."

    # Restaurer le fichier cron système
    sudo cp "$backup_file" "$CRON_FILE"
    sudo chown root:root "$CRON_FILE"
    sudo chmod 644 "$CRON_FILE"

    # Recharger cron
    sudo systemctl reload cron 2>/dev/null || sudo service cron reload 2>/dev/null || true

    log "SUCCESS" "Configuration cron restaurée"
}

# Analyse des arguments
VERBOSE=true
QUIET=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -u|--user)
            CRON_USER="$2"
            shift 2
            ;;
        -f|--file)
            CRON_FILE="$2"
            shift 2
            ;;
        -q|--quiet)
            VERBOSE=false
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -*)
            echo "Option inconnue: $1"
            show_help
            exit 1
            ;;
        *)
            break
            ;;
    esac
done

COMMAND="${1:-status}"

# Vérifier les prérequis pour la plupart des commandes
case "$COMMAND" in
    install|uninstall|enable|disable|test|backup|restore)
        check_prerequisites
        ;;
esac

# Exécuter la commande
case "$COMMAND" in
    install)
        install_cron
        ;;
    uninstall)
        uninstall_cron
        ;;
    status)
        show_status
        ;;
    list)
        list_cron
        ;;
    enable)
        toggle_cron enable
        ;;
    disable)
        toggle_cron disable
        ;;
    test)
        test_cron
        ;;
    logs)
        if [[ "${2:-}" == "--summary" ]]; then
            show_logs true
        else
            show_logs false
        fi
        ;;
    backup)
        backup_cron "${2:-}"
        ;;
    restore)
        if [[ -z "${2:-}" ]]; then
            echo "Erreur: spécifiez le fichier de sauvegarde à restaurer"
            exit 1
        fi
        restore_cron "$2"
        ;;
    *)
        echo "Commande inconnue: $COMMAND"
        show_help
        exit 1
        ;;
esac

log "SUCCESS" "Commande $COMMAND exécutée avec succès"
