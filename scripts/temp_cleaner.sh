#!/bin/bash

# Script de nettoyage des fichiers temporaires et du cache système
# Version: 1.0.0
# Auteur: File Management Scripts Project

set -euo pipefail

# Configuration par défaut
LOG_DIR="${LOG_DIR:-/var/log/file-management-scripts}"
DRY_RUN="${DRY_RUN:-false}"
VERBOSE="${VERBOSE:-false}"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fichiers de log
LOG_FILE="$LOG_DIR/temp_cleaner.log"
ERROR_LOG="$LOG_DIR/temp_cleaner_error.log"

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

    # Écrire dans le fichier de log
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
}

# Fonction d'aide
show_help() {
    cat << EOF
Usage: $0 [OPTIONS]

Script de nettoyage des fichiers temporaires et du cache système.

OPTIONS:
    -h, --help              Afficher cette aide
    -d, --dry-run          Mode simulation (affiche seulement les actions)
    -v, --verbose          Mode verbeux
    -q, --quiet            Mode silencieux (messages d'erreur seulement)
    --log-dir DIR          Répertoire pour les fichiers de log (défaut: $LOG_DIR)
    --exclude PATTERN      Exclure les fichiers correspondant au pattern
    --older-than DAYS      Nettoyer seulement les fichiers plus vieux que X jours

EXEMPLES:
    $0                      Nettoyage normal
    $0 --dry-run           Simulation du nettoyage
    $0 --verbose           Nettoyage avec détails
    $0 --older-than 7      Nettoyer fichiers de plus de 7 jours
    $0 --exclude "*.log"   Exclure les fichiers .log du nettoyage

EOF
}

# Gestion des arguments
EXCLUDE_PATTERN=""
OLDER_THAN=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -d|--dry-run)
            DRY_RUN=true
            shift
            ;;
        -v|--verbose)
            VERBOSE=true
            shift
            ;;
        -q|--quiet)
            VERBOSE=false
            shift
            ;;
        --log-dir)
            LOG_DIR="$2"
            LOG_FILE="$LOG_DIR/temp_cleaner.log"
            ERROR_LOG="$LOG_DIR/temp_cleaner_error.log"
            shift 2
            ;;
        --exclude)
            EXCLUDE_PATTERN="$2"
            shift 2
            ;;
        --older-than)
            OLDER_THAN="$2"
            shift 2
            ;;
        *)
            echo "Option inconnue: $1" >&2
            show_help
            exit 1
            ;;
    esac
done

# Fonction de nettoyage des fichiers temporaires
clean_temp_files() {
    local temp_dirs=(
        "/tmp"
        "/var/tmp"
        "$HOME/.cache"
        "/var/cache"
    )

    local total_cleaned=0
    local total_size=0

    log "INFO" "Démarrage du nettoyage des fichiers temporaires..."

    for dir in "${temp_dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            log "WARN" "Le répertoire $dir n'existe pas, ignoré"
            continue
        fi

        log "INFO" "Nettoyage de $dir..."

        # Construire la commande find
        local find_cmd="find '$dir' -type f"

        if [ -n "$OLDER_THAN" ]; then
            find_cmd="$find_cmd -mtime +$OLDER_THAN"
        fi

        if [ -n "$EXCLUDE_PATTERN" ]; then
            find_cmd="$find_cmd ! -name '$EXCLUDE_PATTERN'"
        fi

        find_cmd="$find_cmd -exec ls -la {} \;"

        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - voici les fichiers qui seraient supprimés :"
            eval "$find_cmd" | head -10
            if [ $(eval "$find_cmd" | wc -l) -gt 10 ]; then
                log "INFO" "... et $(($(eval "$find_cmd" | wc -l) - 10)) autres fichiers"
            fi
        else
            # Calculer l'espace avant nettoyage
            local before_size=$(du -sb "$dir" 2>/dev/null | cut -f1 || echo "0")

            # Supprimer les fichiers
            local delete_cmd="$find_cmd -delete"

            if [ "$VERBOSE" = "true" ]; then
                log "INFO" "Suppression des fichiers temporaires..."
                eval "$delete_cmd"
            else
                eval "$delete_cmd" >/dev/null 2>&1
            fi

            # Calculer l'espace après nettoyage
            local after_size=$(du -sb "$dir" 2>/dev/null | cut -f1 || echo "0")

            local cleaned_size=$((before_size - after_size))
            total_size=$((total_size + cleaned_size))

            log "SUCCESS" "Nettoyage de $dir terminé (espace libéré: $(numfmt --to=iec $cleaned_size))"
        fi
    done

    if [ "$DRY_RUN" = "true" ]; then
        log "INFO" "Mode simulation - aucun fichier supprimé"
    else
        log "SUCCESS" "Nettoyage terminé! Espace total libéré: $(numfmt --to=iec $total_size)"
    fi
}

# Fonction de nettoyage du cache des paquets
clean_package_cache() {
    log "INFO" "Nettoyage du cache des paquets..."

    if command -v apt-get &> /dev/null; then
        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - commande qui serait exécutée: apt-get autoremove -y && apt-get autoclean"
        else
            log "INFO" "Nettoyage des paquets avec apt..."
            sudo apt-get autoremove -y >> "$LOG_FILE" 2>> "$ERROR_LOG" || log "WARN" "Échec du nettoyage apt"
            sudo apt-get autoclean >> "$LOG_FILE" 2>> "$ERROR_LOG" || log "WARN" "Échec du nettoyage autoclean"
            log "SUCCESS" "Cache des paquets nettoyé"
        fi
    fi

    if command -v yum &> /dev/null; then
        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - commande qui serait exécutée: yum autoremove -y && yum clean all"
        else
            log "INFO" "Nettoyage des paquets avec yum..."
            sudo yum autoremove -y >> "$LOG_FILE" 2>> "$ERROR_LOG" || log "WARN" "Échec du nettoyage yum"
            sudo yum clean all >> "$LOG_FILE" 2>> "$ERROR_LOG" || log "WARN" "Échec du nettoyage yum clean"
            log "SUCCESS" "Cache des paquets nettoyé"
        fi
    fi

    if command -v pacman &> /dev/null; then
        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - commande qui serait exécutée: pacman -Sc --noconfirm"
        else
            log "INFO" "Nettoyage des paquets avec pacman..."
            sudo pacman -Sc --noconfirm >> "$LOG_FILE" 2>> "$ERROR_LOG" || log "WARN" "Échec du nettoyage pacman"
            log "SUCCESS" "Cache des paquets nettoyé"
        fi
    fi
}

# Fonction de nettoyage des anciens fichiers de log
clean_old_logs() {
    local log_dirs=(
        "/var/log"
        "$HOME/.cache/log"
    )

    log "INFO" "Nettoyage des anciens fichiers de log..."

    for dir in "${log_dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            continue
        fi

        if [ "$DRY_RUN" = "true" ]; then
            local count=$(find "$dir" -name "*.log" -mtime +7 2>/dev/null | wc -l)
            log "INFO" "Mode simulation - $count fichiers .log anciens trouvés dans $dir"
        else
            find "$dir" -name "*.log" -mtime +7 -delete 2>/dev/null || true
            log "SUCCESS" "Anciens fichiers .log supprimés de $dir"
        fi
    done
}

# Fonction principale
main() {
    log "INFO" "=== Démarrage du nettoyage système ($(date)) ==="

    # Vérifier les permissions
    if [ "$EUID" -ne 0 ] && [ "$DRY_RUN" = "false" ]; then
        log "WARN" "Certaines opérations nécessitent les droits administrateur"
        log "WARN" "Utilisez sudo pour un nettoyage complet"
    fi

    # Exécuter les nettoyages
    clean_temp_files
    clean_package_cache
    clean_old_logs

    log "SUCCESS" "=== Nettoyage terminé ($(date)) ==="
}

# Vérifier les dépendances
check_dependencies() {
    local missing_deps=()

    if ! command -v find &> /dev/null; then
        missing_deps+=("find")
    fi

    if ! command -v du &> /dev/null; then
        missing_deps+=("du")
    fi

    if [ ${#missing_deps[@]} -ne 0 ]; then
        log "ERROR" "Dépendances manquantes: ${missing_deps[*]}"
        exit 1
    fi
}

# Exécution principale
check_dependencies
main "$@"