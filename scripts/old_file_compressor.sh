#!/bin/bash

# Script de compression des anciens fichiers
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
LOG_FILE="$LOG_DIR/old_file_compressor.log"
ERROR_LOG="$LOG_DIR/old_file_compressor_error.log"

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

Script de compression des anciens fichiers pour économiser de l'espace disque.

ARGUMENTS:
    DIRECTORY              Répertoire à analyser (défaut: répertoire actuel)

OPTIONS:
    -h, --help             Afficher cette aide
    -d, --dry-run         Mode simulation (affiche seulement les actions)
    -v, --verbose         Mode verbeux
    -q, --quiet           Mode silencieux (messages d'erreur seulement)
    --log-dir DIR         Répertoire pour les fichiers de log (défaut: $LOG_DIR)
    --days N              Nombre de jours après lesquels compresser (défaut: 30)
    --min-size SIZE       Taille minimale des fichiers à compresser (ex: 1M, 100K)
    --max-depth N         Profondeur maximale de recherche (défaut: 5)
    --exclude PATTERN     Exclure les fichiers correspondant au pattern
    --include PATTERN     Inclure seulement les fichiers correspondant au pattern
    --compression TYPE    Type de compression: gzip, bzip2, xz (défaut: gzip)
    --remove-original     Supprimer l'original après compression
    --archive-dir DIR     Répertoire pour les archives (défaut: même que l'original)

EXEMPLES:
    $0                     Compresser les fichiers de plus de 30 jours
    $0 /home               Analyser le répertoire home
    $0 --days 60 /tmp      Compresser les fichiers de plus de 60 jours
    $0 --dry-run --remove-original /var/log  Simulation avec suppression
    $0 --compression xz --min-size 10M /data  Compression XZ pour gros fichiers

EOF
}

# Configuration des types de fichiers compressibles
COMPRESSIBLE_EXTENSIONS="log,txt,md,xml,json,yml,yaml,csv,sql,htm,html,css,js,py,sh,pl,php,rb,java,c,cpp,h,hpp,cfg,conf,ini,properties"

# Gestion des arguments
DAYS=30
MIN_SIZE=""
MAX_DEPTH=5
EXCLUDE_PATTERN=""
INCLUDE_PATTERN=""
COMPRESSION="gzip"
REMOVE_ORIGINAL=false
ARCHIVE_DIR=""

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
            LOG_FILE="$LOG_DIR/old_file_compressor.log"
            ERROR_LOG="$LOG_DIR/old_file_compressor_error.log"
            shift 2
            ;;
        --days)
            DAYS="$2"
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
        --compression)
            COMPRESSION="$2"
            shift 2
            ;;
        --remove-original)
            REMOVE_ORIGINAL=true
            shift
            ;;
        --archive-dir)
            ARCHIVE_DIR="$2"
            shift 2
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
if ! [[ "$DAYS" =~ ^[0-9]+$ ]] || [ "$DAYS" -lt 1 ]; then
    log "ERROR" "Le nombre de jours doit être un entier positif"
    exit 1
fi

if ! [[ "$MAX_DEPTH" =~ ^[0-9]+$ ]] || [ "$MAX_DEPTH" -lt 1 ]; then
    log "ERROR" "La profondeur maximale doit être un entier positif"
    exit 1
fi

# Fonction de vérification de la compressibilité
is_compressible() {
    local file="$1"
    local extension="${file##*.}"

    # Convertir en minuscules
    extension=$(echo "$extension" | tr '[:upper:]' '[:lower:]')

    # Vérifier si l'extension fait partie des compressibles
    if [[ ",$COMPRESSIBLE_EXTENSIONS," =~ ",$extension," ]]; then
        return 0
    fi

    # Vérifier si c'est déjà un fichier compressé
    case "$extension" in
        "gz"|"bz2"|"xz"|"zip"|"rar"|"7z"|"tar"|"tgz"|"tbz2"|"txz")
            return 1
            ;;
        *)
            # Vérifier si le fichier est du texte
            if file "$file" 2>/dev/null | grep -q "text"; then
                return 0
            fi
            return 1
            ;;
    esac
}

# Fonction de compression d'un fichier
compress_file() {
    local file="$1"
    local original_size
    local compressed_size
    local compression_ratio

    log "INFO" "Compression de: $(basename "$file")"

    if [ "$DRY_RUN" = "true" ]; then
        original_size=$(stat -c%s "$file" 2>/dev/null || echo "0")
        log "INFO" "Mode simulation - fichier de $(numfmt --to=iec $original_size) serait compressé"
        return 0
    fi

    # Taille originale
    original_size=$(stat -c%s "$file" 2>/dev/null || echo "0")

    # Déterminer le répertoire d'archive
    local archive_dir="$ARCHIVE_DIR"
    if [ -z "$archive_dir" ]; then
        archive_dir=$(dirname "$file")
    fi

    # Créer le répertoire d'archive si nécessaire
    mkdir -p "$archive_dir"

    # Nom du fichier compressé
    local compressed_file="$file"

    case "$COMPRESSION" in
        "gzip")
            compressed_file="$file.gz"
            if gzip -c "$file" > "$compressed_file" 2>>"$ERROR_LOG"; then
                log "SUCCESS" "Compression gzip réussie: $(basename "$file")"
            else
                log "ERROR" "Échec de la compression gzip: $file"
                return 1
            fi
            ;;
        "bzip2")
            compressed_file="$file.bz2"
            if bzip2 -c "$file" > "$compressed_file" 2>>"$ERROR_LOG"; then
                log "SUCCESS" "Compression bzip2 réussie: $(basename "$file")"
            else
                log "ERROR" "Échec de la compression bzip2: $file"
                return 1
            fi
            ;;
        "xz")
            compressed_file="$file.xz"
            if xz -c "$file" > "$compressed_file" 2>>"$ERROR_LOG"; then
                log "SUCCESS" "Compression xz réussie: $(basename "$file")"
            else
                log "ERROR" "Échec de la compression xz: $file"
                return 1
            fi
            ;;
        *)
            log "ERROR" "Type de compression non supporté: $COMPRESSION"
            return 1
            ;;
    esac

    # Taille compressée
    compressed_size=$(stat -c%s "$compressed_file" 2>/dev/null || echo "0")

    # Calculer le taux de compression
    if [ "$original_size" -gt 0 ]; then
        compression_ratio=$(( (original_size - compressed_size) * 100 / original_size ))
        log "SUCCESS" "Taux de compression: $compression_ratio% ($(numfmt --to=iec $original_size) -> $(numfmt --to=iec $compressed_size))"
    fi

    # Supprimer l'original si demandé
    if [ "$REMOVE_ORIGINAL" = "true" ]; then
        if rm "$file"; then
            log "SUCCESS" "Original supprimé: $(basename "$file")"
        else
            log "WARN" "Impossible de supprimer l'original: $file"
        fi
    fi

    return 0
}

# Fonction principale de compression
compress_old_files() {
    local total_files=0
    local compressed_files=0
    local total_original_size=0
    local total_compressed_size=0
    local errors=0

    log "INFO" "Recherche de fichiers à compresser dans: $TARGET_DIR"
    log "INFO" "Âge minimum: $DAYS jours, Compression: $COMPRESSION"

    # Construire la commande find
    local find_cmd="find '$TARGET_DIR' -maxdepth $MAX_DEPTH -type f"

    if [ -n "$MIN_SIZE" ]; then
        find_cmd="$find_cmd -size +$MIN_SIZE"
    fi

    # Ajouter les critères de temps
    find_cmd="$find_cmd -mtime +$DAYS"

    # Exécuter la recherche et traiter chaque fichier
    while IFS= read -r -d '' file; do
        # Ignorer les répertoires
        [ -d "$file" ] && continue

        total_files=$((total_files + 1))

        # Vérifier les patterns d'exclusion/inclusion
        if [ -n "$EXCLUDE_PATTERN" ] && [[ "$file" =~ $EXCLUDE_PATTERN ]]; then
            log "INFO" "Fichier exclu par pattern: $(basename "$file")"
            continue
        fi

        if [ -n "$INCLUDE_PATTERN" ] && [[ ! "$file" =~ $INCLUDE_PATTERN ]]; then
            log "INFO" "Fichier non inclus par pattern: $(basename "$file")"
            continue
        fi

        # Vérifier si le fichier est compressible
        if ! is_compressible "$file"; then
            log "INFO" "Fichier non compressible ignoré: $(basename "$file")"
            continue
        fi

        # Vérifier les permissions
        if [ ! -r "$file" ]; then
            log "WARN" "Aucun droit de lecture sur: $(basename "$file")"
            continue
        fi

        if [ ! -w "$(dirname "$file")" ]; then
            log "WARN" "Aucun droit d'écriture dans le répertoire de: $(basename "$file")"
            continue
        fi

        # Compresser le fichier
        if compress_file "$file"; then
            compressed_files=$((compressed_files + 1))

            if [ "$DRY_RUN" = "false" ]; then
                local original_size=$(stat -c%s "$file" 2>/dev/null || echo "0")
                total_original_size=$((total_original_size + original_size))

                # Si l'original existe encore, compter sa taille
                if [ -f "$file" ]; then
                    local current_size=$(stat -c%s "$file" 2>/dev/null || echo "0")
                    total_original_size=$((total_original_size + current_size))
                fi

                # Taille du fichier compressé
                local compressed_name="$file"
                case "$COMPRESSION" in
                    "gzip") compressed_name="$file.gz" ;;
                    "bzip2") compressed_name="$file.bz2" ;;
                    "xz") compressed_name="$file.xz" ;;
                esac

                if [ -f "$compressed_name" ]; then
                    local comp_size=$(stat -c%s "$compressed_name" 2>/dev/null || echo "0")
                    total_compressed_size=$((total_compressed_size + comp_size))
                fi
            fi
        else
            errors=$((errors + 1))
        fi

    done < <(eval "$find_cmd -print0" 2>/dev/null)

    # Résumé
    if [ "$DRY_RUN" = "true" ]; then
        log "INFO" "Mode simulation - $total_files fichiers trouvés"
    else
        log "SUCCESS" "Compression terminée: $compressed_files/$total_files fichiers compressés"
        if [ $total_files -gt 0 ]; then
            local success_rate=$(( compressed_files * 100 / total_files ))
            log "SUCCESS" "Taux de succès: $success_rate%"

            if [ $total_original_size -gt 0 ]; then
                local total_ratio=$(( (total_original_size - total_compressed_size) * 100 / total_original_size ))
                log "SUCCESS" "Espace économisé: $(numfmt --to=iec $((total_original_size - total_compressed_size))) ($total_ratio%)"
            fi
        fi

        if [ $errors -gt 0 ]; then
            log "WARN" "$errors erreurs rencontrées pendant la compression"
        fi
    fi
}

# Fonction principale
main() {
    log "INFO" "=== Démarrage de la compression ($(date)) ==="

    # Vérifications préliminaires
    if [ ! -r "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit de lecture sur le répertoire: $TARGET_DIR"
        exit 1
    fi

    if [ ! -w "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit d'écriture sur le répertoire: $TARGET_DIR"
        exit 1
    fi

    # Vérifier que l'outil de compression est disponible
    case "$COMPRESSION" in
        "gzip")
            if ! command -v gzip &> /dev/null; then
                log "ERROR" "gzip n'est pas installé"
                exit 1
            fi
            ;;
        "bzip2")
            if ! command -v bzip2 &> /dev/null; then
                log "ERROR" "bzip2 n'est pas installé"
                exit 1
            fi
            ;;
        "xz")
            if ! command -v xz &> /dev/null; then
                log "ERROR" "xz n'est pas installé"
                exit 1
            fi
            ;;
    esac

    # Compresser les anciens fichiers
    compress_old_files

    log "SUCCESS" "=== Compression terminée ($(date)) ==="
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

    if ! command -v file &> /dev/null; then
        missing_deps+=("file")
    fi

    case "$COMPRESSION" in
        "gzip")
            if ! command -v gzip &> /dev/null; then
                missing_deps+=("gzip")
            fi
            ;;
        "bzip2")
            if ! command -v bzip2 &> /dev/null; then
                missing_deps+=("bzip2")
            fi
            ;;
        "xz")
            if ! command -v xz &> /dev/null; then
                missing_deps+=("xz")
            fi
            ;;
    esac

    if [ ${#missing_deps[@]} -ne 0 ]; then
        log "ERROR" "Dépendances manquantes: ${missing_deps[*]}"
        exit 1
    fi
}

# Exécution principale
check_dependencies
main "$@"