#!/bin/bash

# Script de nettoyage hebdomadaire automatisé
# Version: 1.0.0
# Auteur: File Management Scripts Project

# Description: Ce script combine plusieurs opérations de nettoyage pour une maintenance
# système hebdomadaire complète et automatisée.

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${LOG_DIR:-/var/log/file-management-scripts}"
VERBOSE="${VERBOSE:-true}"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction de journalisation
log() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Créer le répertoire de log si nécessaire
    mkdir -p "$LOG_DIR"

    # Afficher selon le niveau de verbosité
    case "$level" in
        "INFO")
            if [ "$VERBOSE" = "true" ]; then
                echo -e "${BLUE}[INFO]${NC} $message"
            fi
            ;;
        "WARN")
            echo -e "${YELLOW}[WARN]${NC} $message"
            ;;
        "ERROR")
            echo -e "${RED}[ERROR]${NC} $message"
            ;;
        "SUCCESS")
            echo -e "${GREEN}[SUCCESS]${NC} $message"
            ;;
    esac

    # Écrire dans le fichier de log hebdomadaire
    echo "[$timestamp] [$level] $message" >> "$LOG_DIR/weekly_cleanup.log"
}

# Fonction d'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Script de nettoyage hebdomadaire automatisé.

OPTIONS:
    -h, --help          Afficher cette aide
    -q, --quiet         Mode silencieux
    -v, --verbose       Mode verbeux (défaut)
    --dry-run          Mode simulation
    --skip-temp        Ignorer le nettoyage des fichiers temporaires
    --skip-packages    Ignorer le nettoyage des paquets
    --skip-logs        Ignorer le nettoyage des logs
    --skip-organize    Ignorer l'organisation des fichiers
    --skip-duplicates  Ignorer la recherche de doublons
    --skip-compress    Ignorer la compression des anciens fichiers

EXEMPLES:
    $0                  Nettoyage hebdomadaire complet
    $0 --dry-run       Simulation du nettoyage
    $0 --skip-packages --skip-duplicates  Nettoyage personnalisé

EOF
}

# Gestion des arguments
DRY_RUN=false
SKIP_TEMP=false
SKIP_PACKAGES=false
SKIP_LOGS=false
SKIP_ORGANIZE=false
SKIP_DUPLICATES=false
SKIP_COMPRESS=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -q|--quiet)
            VERBOSE=false
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --skip-temp)
            SKIP_TEMP=true
            shift
            ;;
        --skip-packages)
            SKIP_PACKAGES=true
            shift
            ;;
        --skip-logs)
            SKIP_LOGS=true
            shift
            ;;
        --skip-organize)
            SKIP_ORGANIZE=true
            shift
            ;;
        --skip-duplicates)
            SKIP_DUPLICATES=true
            shift
            ;;
        --skip-compress)
            SKIP_COMPRESS=true
            shift
            ;;
        -*)
            echo "Option inconnue: $1" >&2
            show_help
            exit 1
            ;;
    esac
done

# Fonction de vérification des prérequis
check_prerequisites() {
    log "INFO" "Vérification des prérequis..."

    # Vérifier que les scripts existent
    local required_scripts=(
        "$SCRIPT_DIR/scripts/temp_cleaner.sh"
        "$SCRIPT_DIR/scripts/file_organizer.sh"
        "$SCRIPT_DIR/scripts/duplicate_finder.sh"
        "$SCRIPT_DIR/scripts/old_file_compressor.sh"
    )

    for script in "${required_scripts[@]}"; do
        if [ ! -f "$script" ]; then
            log "ERROR" "Script manquant: $script"
            exit 1
        fi

        if [ ! -x "$script" ]; then
            log "WARN" "Script non exécutable: $script"
            chmod +x "$script"
            log "INFO" "Droits d'exécution ajoutés: $script"
        fi
    done

    log "SUCCESS" "Tous les prérequis sont satisfaits"
}

# Fonction de nettoyage des fichiers temporaires
clean_temp_files() {
    if [ "$SKIP_TEMP" = "true" ]; then
        log "INFO" "Nettoyage des fichiers temporaires ignoré"
        return
    fi

    log "INFO" "Nettoyage des fichiers temporaires..."

    local cmd="$SCRIPT_DIR/scripts/temp_cleaner.sh"
    if [ "$DRY_RUN" = "true" ]; then
        cmd="$cmd --dry-run"
    fi

    if [ "$VERBOSE" = "false" ]; then
        cmd="$cmd --quiet"
    fi

    if ! $cmd; then
        log "ERROR" "Échec du nettoyage des fichiers temporaires"
        return 1
    fi

    log "SUCCESS" "Nettoyage des fichiers temporaires terminé"
}

# Fonction de nettoyage du système
clean_system() {
    if [ "$SKIP_PACKAGES" = "true" ] && [ "$SKIP_LOGS" = "true" ]; then
        log "INFO" "Nettoyage système ignoré"
        return
    fi

    log "INFO" "Nettoyage du système..."

    # Nettoyer les paquets si demandé
    if [ "$SKIP_PACKAGES" = "false" ]; then
        log "INFO" "Nettoyage des paquets..."
        if command -v apt-get &> /dev/null; then
            if [ "$DRY_RUN" = "true" ]; then
                log "INFO" "Mode simulation - commandes apt qui seraient exécutées:"
                log "INFO" "  sudo apt-get autoremove -y"
                log "INFO" "  sudo apt-get autoclean"
            else
                if ! sudo apt-get autoremove -y >> "$LOG_DIR/weekly_cleanup.log" 2>&1; then
                    log "WARN" "Échec de apt-get autoremove"
                fi
                if ! sudo apt-get autoclean >> "$LOG_DIR/weekly_cleanup.log" 2>&1; then
                    log "WARN" "Échec de apt-get autoclean"
                fi
            fi
        fi
    fi

    # Nettoyer les anciens logs si demandé
    if [ "$SKIP_LOGS" = "false" ]; then
        log "INFO" "Nettoyage des anciens fichiers de log..."
        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - fichiers .log de plus de 7 jours qui seraient supprimés"
            find /var/log -name "*.log" -mtime +7 2>/dev/null | wc -l | xargs echo " fichiers trouvés"
        else
            find /var/log -name "*.log" -mtime +7 -delete 2>/dev/null || true
            log "SUCCESS" "Anciens fichiers .log supprimés"
        fi
    fi

    log "SUCCESS" "Nettoyage système terminé"
}

# Fonction d'organisation des fichiers utilisateur
organize_user_files() {
    if [ "$SKIP_ORGANIZE" = "true" ]; then
        log "INFO" "Organisation des fichiers ignorée"
        return
    fi

    log "INFO" "Organisation des fichiers utilisateur..."

    local user_dirs=(
        "$HOME/Documents"
        "$HOME/Downloads"
        "$HOME/Desktop"
        "$HOME/Pictures"
        "$HOME/Videos"
        "$HOME/Music"
    )

    for dir in "${user_dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            log "INFO" "Répertoire non trouvé, ignoré: $dir"
            continue
        fi

        log "INFO" "Organisation de: $dir"

        local cmd="$SCRIPT_DIR/scripts/file_organizer.sh"
        if [ "$DRY_RUN" = "true" ]; then
            cmd="$cmd --dry-run"
        fi

        cmd="$cmd --create-dirs --max-depth 2 '$dir'"

        if [ "$VERBOSE" = "false" ]; then
            cmd="$cmd --quiet"
        fi

        if ! $cmd; then
            log "WARN" "Échec de l'organisation de: $dir"
        fi
    done

    log "SUCCESS" "Organisation des fichiers utilisateur terminée"
}

# Fonction de recherche et gestion des doublons
manage_duplicates() {
    if [ "$SKIP_DUPLICATES" = "true" ]; then
        log "INFO" "Gestion des doublons ignorée"
        return
    fi

    log "INFO" "Recherche et gestion des doublons..."

    local search_dirs=(
        "$HOME/Documents"
        "$HOME/Downloads"
        "$HOME/Pictures"
        "$HOME/Music"
    )

    for dir in "${search_dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            log "INFO" "Répertoire non trouvé, ignoré: $dir"
            continue
        fi

        log "INFO" "Analyse des doublons dans: $dir"

        local cmd="$SCRIPT_DIR/scripts/duplicate_finder.sh"
        if [ "$DRY_RUN" = "true" ]; then
            cmd="$cmd --dry-run"
        fi

        cmd="$cmd --method size --action list --max-depth 3 '$dir'"

        if [ "$VERBOSE" = "false" ]; then
            cmd="$cmd --quiet"
        fi

        if ! $cmd; then
            log "WARN" "Échec de l'analyse des doublons de: $dir"
        fi
    done

    log "SUCCESS" "Gestion des doublons terminée"
}

# Fonction de compression des anciens fichiers
compress_old_files() {
    if [ "$SKIP_COMPRESS" = "true" ]; then
        log "INFO" "Compression des anciens fichiers ignorée"
        return
    fi

    log "INFO" "Compression des anciens fichiers..."

    local compress_dirs=(
        "$HOME/Documents"
        "$HOME/Downloads"
        "/var/log"
    )

    for dir in "${compress_dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            log "INFO" "Répertoire non trouvé, ignoré: $dir"
            continue
        fi

        log "INFO" "Compression dans: $dir"

        local cmd="$SCRIPT_DIR/scripts/old_file_compressor.sh"
        if [ "$DRY_RUN" = "true" ]; then
            cmd="$cmd --dry-run"
        fi

        cmd="$cmd --days 30 --min-size 100K --max-depth 3 '$dir'"

        if [ "$VERBOSE" = "false" ]; then
            cmd="$cmd --quiet"
        fi

        if ! $cmd; then
            log "WARN" "Échec de la compression dans: $dir"
        fi
    done

    log "SUCCESS" "Compression des anciens fichiers terminée"
}

# Fonction de génération du rapport
generate_report() {
    log "INFO" "Génération du rapport de nettoyage..."

    local report_file="$LOG_DIR/weekly_cleanup_report_$(date +%Y%m%d_%H%M%S).txt"

    cat > "$report_file" << EOF
RAPPORT DE NETTOYAGE HEBDOMADAIRE
================================
Date: $(date)
Mode: $([ "$DRY_RUN" = "true" ] && echo "SIMULATION" || echo "RÉEL")
Heure de début: $(date '+%H:%M:%S')

OPÉRATIONS RÉALISÉES:
---------------------
$(if [ "$SKIP_TEMP" = "false" ]; then echo "✓ Nettoyage des fichiers temporaires" ; fi)
$(if [ "$SKIP_PACKAGES" = "false" ]; then echo "✓ Nettoyage des paquets" ; fi)
$(if [ "$SKIP_LOGS" = "false" ]; then echo "✓ Nettoyage des anciens logs" ; fi)
$(if [ "$SKIP_ORGANIZE" = "false" ]; then echo "✓ Organisation des fichiers utilisateur" ; fi)
$(if [ "$SKIP_DUPLICATES" = "false" ]; then echo "✓ Recherche de doublons" ; fi)
$(if [ "$SKIP_COMPRESS" = "false" ]; then echo "✓ Compression des anciens fichiers" ; fi)

RÉSUMÉ:
--------
$(if [ "$DRY_RUN" = "true" ]; then echo "Mode simulation - aucune modification réelle" ; else echo "Nettoyage réel effectué" ; fi)

Fichiers de log:
- Journal détaillé: $LOG_DIR/weekly_cleanup.log
- Logs des scripts individuels dans: $LOG_DIR/

Pour plus de détails, consultez les fichiers de log individuels.
EOF

    log "SUCCESS" "Rapport généré: $report_file"
}

# Fonction principale
main() {
    local start_time=$(date +%s)

    log "SUCCESS" "=== DÉBUT DU NETTOYAGE HEBDOMADAIRE ($(date)) ==="

    # Vérifications préliminaires
    check_prerequisites

    # Exécuter les opérations de nettoyage
    clean_temp_files
    clean_system
    organize_user_files
    manage_duplicates
    compress_old_files

    # Générer le rapport
    generate_report

    local end_time=$(date +%s)
    local duration=$((end_time - start_time))

    log "SUCCESS" "=== NETTOYAGE HEBDOMADAIRE TERMINÉ ($(date)) ==="
    log "INFO" "Durée totale: ${duration}s"

    if [ "$DRY_RUN" = "true" ]; then
        log "INFO" "Mode simulation - exécutez sans --dry-run pour un nettoyage réel"
    fi
}

# Exécution principale
main "$@"