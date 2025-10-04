#!/bin/bash

# Script de détection et gestion des fichiers en double
# Version: 1.0.0
# Auteur: File Management Scripts Project

set -euo pipefail

# Configuration par défaut
LOG_DIR="${LOG_DIR:-/var/log/file-management-scripts}"
DRY_RUN="${DRY_RUN:-false}"
VERBOSE="${VERBOSE:-false}"
TARGET_DIR="${TARGET_DIR:-}"

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fichiers de log
LOG_FILE="$LOG_DIR/duplicate_finder.log"
ERROR_LOG="$LOG_DIR/duplicate_finder_error.log"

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
Usage: $0 [OPTIONS] [DIRECTORY]

Script de détection et gestion des fichiers en double.

ARGUMENTS:
    DIRECTORY              Répertoire à analyser (défaut: répertoire actuel)

OPTIONS:
    -h, --help             Afficher cette aide
    -d, --dry-run         Mode simulation (affiche seulement les actions)
    -v, --verbose         Mode verbeux
    -q, --quiet           Mode silencieux (messages d'erreur seulement)
    --log-dir DIR         Répertoire pour les fichiers de log (défaut: $LOG_DIR)
    --min-size SIZE       Taille minimale des fichiers à analyser (ex: 1M, 100K)
    --max-depth N         Profondeur maximale de recherche (défaut: 10)
    --exclude PATTERN     Exclure les fichiers correspondant au pattern
    --include PATTERN     Inclure seulement les fichiers correspondant au pattern
    --method METHOD       Méthode de comparaison: size, name, hash (défaut: size)
    --action ACTION       Action sur les doublons: list, delete, move (défaut: list)
    --move-dir DIR        Répertoire pour déplacer les doublons (avec --action move)
    --keep-newer          Garder les fichiers les plus récents (avec --action delete)
    --keep-older          Garder les fichiers les plus anciens (avec --action delete)

EXEMPLES:
    $0                     Lister les doublons dans le répertoire actuel
    $0 /home               Analyser le répertoire home
    $0 --method hash /tmp  Analyse par empreinte numérique
    $0 --action delete --keep-newer /tmp  Supprimer les anciens doublons
    $0 --action move --move-dir /tmp/doublons /home  Déplacer les doublons

EOF
}

# Gestion des arguments
MIN_SIZE=""
MAX_DEPTH=10
EXCLUDE_PATTERN=""
INCLUDE_PATTERN=""
METHOD="size"
ACTION="list"
MOVE_DIR=""
KEEP_NEWER=false
KEEP_OLDER=false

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
            LOG_FILE="$LOG_DIR/duplicate_finder.log"
            ERROR_LOG="$LOG_DIR/duplicate_finder_error.log"
            shift 2
            ;;
        --min-size)
            MIN_SIZE="$2"
            shift 2
            ;;
        --max-depth)
            MAX_DEPTH="$2"
            shift 2
            ;;
        --exclude)
            EXCLUDE_PATTERN="$2"
            shift 2
            ;;
        --include)
            INCLUDE_PATTERN="$2"
            shift 2
            ;;
        --method)
            METHOD="$2"
            shift 2
            ;;
        --action)
            ACTION="$2"
            shift 2
            ;;
        --move-dir)
            MOVE_DIR="$2"
            shift 2
            ;;
        --keep-newer)
            KEEP_NEWER=true
            shift
            ;;
        --keep-older)
            KEEP_OLDER=true
            shift
            ;;
        -*)
            echo "Option inconnue: $1" >&2
            show_help
            exit 1
            ;;
        *)
            if [ -z "$TARGET_DIR" ] && [ -d "$1" ]; then
                TARGET_DIR="$1"
            else
                echo "Argument invalide ou répertoire déjà spécifié: $1" >&2
                show_help
                exit 1
            fi
            shift
            ;;
    esac
done

# Définir le répertoire cible
if [ -z "$TARGET_DIR" ]; then
    TARGET_DIR="$(pwd)"
fi

# Vérifier que le répertoire existe
if [ ! -d "$TARGET_DIR" ]; then
    log "ERROR" "Le répertoire cible n'existe pas: $TARGET_DIR"
    exit 1
fi

# Validation des arguments
if [ "$ACTION" = "move" ] && [ -z "$MOVE_DIR" ]; then
    log "ERROR" "L'option --move-dir est requise avec --action move"
    exit 1
fi

if [ "$ACTION" = "delete" ] && [ "$KEEP_NEWER" = "true" ] && [ "$KEEP_OLDER" = "true" ]; then
    log "ERROR" "Choisissez seulement une option entre --keep-newer et --keep-older"
    exit 1
fi

# Fonction de génération d'empreinte numérique
generate_hash() {
    local file="$1"
    local method="$2"

    case "$method" in
        "md5")
            md5sum "$file" 2>/dev/null | cut -d' ' -f1 || echo ""
            ;;
        "sha1")
            sha1sum "$file" 2>/dev/null | cut -d' ' -f1 || echo ""
            ;;
        "sha256")
            sha256sum "$file" 2>/dev/null | cut -d' ' -f1 || echo ""
            ;;
        *)
            log "ERROR" "Méthode de hash inconnue: $method"
            exit 1
            ;;
    esac
}

# Fonction de recherche des doublons
find_duplicates() {
    local duplicates_found=0
    local total_processed=0

    log "INFO" "Recherche de doublons dans: $TARGET_DIR (méthode: $METHOD)"

    # Construire la commande find de base
    local find_cmd="find '$TARGET_DIR' -type f"

    if [ -n "$MIN_SIZE" ]; then
        find_cmd="$find_cmd -size +$MIN_SIZE"
    fi

    find_cmd="$find_cmd -exec ls -la {} \;"

    # Appliquer les filtres d'exclusion/inclusion si nécessaire
    local files_list=()
    while IFS= read -r -d '' file; do
        # Vérifier les patterns d'exclusion/inclusion
        if [ -n "$EXCLUDE_PATTERN" ] && [[ "$file" =~ $EXCLUDE_PATTERN ]]; then
            continue
        fi

        if [ -n "$INCLUDE_PATTERN" ] && [[ ! "$file" =~ $INCLUDE_PATTERN ]]; then
            continue
        fi

        files_list+=("$file")
    done < <(find "$TARGET_DIR" -maxdepth "$MAX_DEPTH" -type f -print0 2>/dev/null)

    # Analyser les fichiers selon la méthode choisie
    case "$METHOD" in
        "size")
            find_duplicates_by_size
            ;;
        "name")
            find_duplicates_by_name
            ;;
        "hash")
            find_duplicates_by_hash
            ;;
        *)
            log "ERROR" "Méthode inconnue: $METHOD"
            exit 1
            ;;
    esac
}

# Recherche par taille
find_duplicates_by_size() {
    declare -A size_groups

    for file in "${files_list[@]}"; do
        local size=$(stat -c%s "$file" 2>/dev/null || echo "0")
        local name=$(basename "$file")

        # Ignorer les fichiers trop petits ou sans taille
        if [ "$size" = "0" ]; then
            continue
        fi

        if [ -z "${size_groups[$size]-}" ]; then
            size_groups[$size]="$file"
        else
            size_groups[$size]="${size_groups[$size]}|$file"
        fi
    done

    # Analyser les groupes de même taille
    for size in "${!size_groups[@]}"; do
        local files="${size_groups[$size]}"
        if [[ "$files" =~ "|" ]]; then
            IFS='|' read -ra file_array <<< "$files"
            if [ ${#file_array[@]} -gt 1 ]; then
                process_duplicate_group "${file_array[@]}"
                duplicates_found=$((duplicates_found + ${#file_array[@]} - 1))
            fi
        fi
    done
}

# Recherche par nom
find_duplicates_by_name() {
    declare -A name_groups

    for file in "${files_list[@]}"; do
        local name=$(basename "$file")

        if [ -z "${name_groups[$name]-}" ]; then
            name_groups[$name]="$file"
        else
            name_groups[$name]="${name_groups[$name]}|$file"
        fi
    done

    # Analyser les groupes de même nom
    for name in "${!name_groups[@]}"; do
        local files="${name_groups[$name]}"
        if [[ "$files" =~ "|" ]]; then
            IFS='|' read -ra file_array <<< "$files"
            if [ ${#file_array[@]} -gt 1 ]; then
                process_duplicate_group "${file_array[@]}"
                duplicates_found=$((duplicates_found + ${#file_array[@]} - 1))
            fi
        fi
    done
}

# Recherche par empreinte numérique
find_duplicates_by_hash() {
    declare -A hash_groups

    for file in "${files_list[@]}"; do
        local hash=$(generate_hash "$file" "md5")

        if [ -z "$hash" ]; then
            continue
        fi

        if [ -z "${hash_groups[$hash]-}" ]; then
            hash_groups[$hash]="$file"
        else
            hash_groups[$hash]="${hash_groups[$hash]}|$file"
        fi
    done

    # Analyser les groupes de même hash
    for hash in "${!hash_groups[@]}"; do
        local files="${hash_groups[$hash]}"
        if [[ "$files" =~ "|" ]]; then
            IFS='|' read -ra file_array <<< "$files"
            if [ ${#file_array[@]} -gt 1 ]; then
                process_duplicate_group "${file_array[@]}"
                duplicates_found=$((duplicates_found + ${#file_array[@]} - 1))
            fi
        fi
    done
}

# Traitement d'un groupe de fichiers en double
process_duplicate_group() {
    local files=("$@")
    local first_file="${files[0]}"

    log "INFO" "Doublons trouvés pour: $(basename "$first_file")"

    if [ "$VERBOSE" = "true" ]; then
        for file in "${files[@]}"; do
            local size=$(stat -c%s "$file" 2>/dev/null || echo "?")
            local mtime=$(stat -c%y "$file" 2>/dev/null || echo "?")
            log "INFO" "  - $file (${size} bytes, modifié: $mtime)"
        done
    fi

    case "$ACTION" in
        "list")
            # Ne rien faire, juste lister
            ;;
        "delete")
            delete_duplicates "${files[@]}"
            ;;
        "move")
            move_duplicates "${files[@]}"
            ;;
    esac
}

# Suppression des doublons
delete_duplicates() {
    local files=("$@")
    local first_file="${files[0]}"

    log "INFO" "Traitement des doublons pour: $(basename "$first_file")"

    # Garder le premier fichier, supprimer les autres
    for ((i=1; i<${#files[@]}; i++)); do
        local file="${files[$i]}"

        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - suppression: $file"
        else
            if [ "$KEEP_NEWER" = "true" ]; then
                # Garder le fichier le plus récent
                local first_mtime=$(stat -c%Y "$first_file" 2>/dev/null || echo "0")
                local current_mtime=$(stat -c%Y "$file" 2>/dev/null || echo "0")

                if [ "$current_mtime" -gt "$first_mtime" ]; then
                    # Le fichier actuel est plus récent, supprimer l'ancien
                    if rm "$first_file"; then
                        log "SUCCESS" "Supprimé (plus ancien): $(basename "$first_file")"
                    fi
                    first_file="$file"
                else
                    # Supprimer le fichier actuel
                    if rm "$file"; then
                        log "SUCCESS" "Supprimé: $(basename "$file")"
                    fi
                fi
            elif [ "$KEEP_OLDER" = "true" ]; then
                # Garder le fichier le plus ancien
                local first_mtime=$(stat -c%Y "$first_file" 2>/dev/null || echo "0")
                local current_mtime=$(stat -c%Y "$file" 2>/dev/null || echo "0")

                if [ "$current_mtime" -lt "$first_mtime" ]; then
                    # Le fichier actuel est plus ancien, supprimer le récent
                    if rm "$first_file"; then
                        log "SUCCESS" "Supprimé (plus récent): $(basename "$first_file")"
                    fi
                    first_file="$file"
                else
                    # Supprimer le fichier actuel
                    if rm "$file"; then
                        log "SUCCESS" "Supprimé: $(basename "$file")"
                    fi
                fi
            else
                # Supprimer simplement le fichier actuel
                if rm "$file"; then
                    log "SUCCESS" "Supprimé: $(basename "$file")"
                fi
            fi
        fi
    done
}

# Déplacement des doublons
move_duplicates() {
    local files=("$@")
    local first_file="${files[0]}"

    # Créer le répertoire de destination s'il n'existe pas
    if [ "$DRY_RUN" = "false" ]; then
        mkdir -p "$MOVE_DIR"
    fi

    log "INFO" "Déplacement des doublons vers: $MOVE_DIR"

    # Garder le premier fichier, déplacer les autres
    for ((i=1; i<${#files[@]}; i++)); do
        local file="${files[$i]}"
        local filename=$(basename "$file")

        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - déplacement: $file -> $MOVE_DIR/"
        else
            if mv "$file" "$MOVE_DIR/"; then
                log "SUCCESS" "Déplacé: $filename -> $MOVE_DIR/"
            else
                log "ERROR" "Erreur lors du déplacement: $file"
            fi
        fi
    done
}

# Fonction principale
main() {
    log "INFO" "=== Démarrage de la recherche de doublons ($(date)) ==="

    # Vérifications préliminaires
    if [ ! -r "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit de lecture sur le répertoire: $TARGET_DIR"
        exit 1
    fi

    if [ "$ACTION" = "delete" ] && [ ! -w "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit en écriture sur le répertoire: $TARGET_DIR"
        exit 1
    fi

    if [ "$ACTION" = "move" ] && [ ! -w "$MOVE_DIR" ]; then
        log "ERROR" "Aucun droit en écriture sur le répertoire de destination: $MOVE_DIR"
        exit 1
    fi

    # Rechercher les doublons
    find_duplicates

    log "SUCCESS" "=== Recherche terminée ($(date)) ==="
}

# Vérifier les dépendances
check_dependencies() {
    local missing_deps=()

    if ! command -v find &> /dev/null; then
        missing_deps+=("find")
    fi

    if ! command -v stat &> /dev/null; then
        missing_deps+=("stat")
    fi

    if ! command -v basename &> /dev/null; then
        missing_deps+=("basename")
    fi

    if [ "$METHOD" = "hash" ]; then
        if ! command -v md5sum &> /dev/null; then
            missing_deps+=("md5sum")
        fi
    fi

    if [ ${#missing_deps[@]} -ne 0 ]; then
        log "ERROR" "Dépendances manquantes: ${missing_deps[*]}"
        exit 1
    fi
}

# Exécution principale
check_dependencies
main "$@"