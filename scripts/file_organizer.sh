#!/bin/bash

# Script d'organisation automatique des fichiers par type et extension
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
LOG_FILE="$LOG_DIR/file_organizer.log"
ERROR_LOG="$LOG_DIR/file_organizer_error.log"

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

Script d'organisation automatique des fichiers par type et extension.

ARGUMENTS:
    DIRECTORY              Répertoire à organiser (défaut: répertoire actuel)

OPTIONS:
    -h, --help             Afficher cette aide
    -d, --dry-run         Mode simulation (affiche seulement les actions)
    -v, --verbose         Mode verbeux
    -q, --quiet           Mode silencieux (messages d'erreur seulement)
    --log-dir DIR         Répertoire pour les fichiers de log (défaut: $LOG_DIR)
    --target-dir DIR      Répertoire de destination pour l'organisation
    --create-dirs         Créer automatiquement les répertoires cibles
    --max-depth N         Profondeur maximale de recherche (défaut: 3)
    --exclude PATTERN     Exclure les fichiers correspondant au pattern
    --include PATTERN     Inclure seulement les fichiers correspondant au pattern

EXEMPLES:
    $0                     Organiser le répertoire actuel
    $0 /chemin/vers/dossier   Organiser un répertoire spécifique
    $0 --dry-run /tmp        Simulation de l'organisation
    $0 --create-dirs /mnt/data Créer automatiquement les répertoires
    $0 --exclude "*.tmp" /home Exclure les fichiers .tmp

EOF
}

# Configuration des répertoires par type de fichier
declare -A FILE_TYPES=(
    # Images
    ["Images"]="jpg,jpeg,png,gif,bmp,tiff,svg,webp,ico,heic,raw,cr2,nef,arw,dng"

    # Vidéos
    ["Videos"]="mp4,avi,mkv,mov,wmv,flv,webm,m4v,3gp,ogv,mpg,mpeg"

    # Audio
    ["Audio"]="mp3,wav,flac,aac,ogg,wma,m4a,aiff,au"

    # Documents
    ["Documents"]="pdf,doc,docx,xls,xlsx,ppt,pptx,txt,rtf,odt,ods,odp"

    # Archives
    ["Archives"]="zip,rar,7z,tar,gz,bz2,xz,tgz,tbz2"

    # Code source
    ["Code"]="c,cpp,h,hpp,java,py,js,ts,php,rb,go,rs,swift,kt,scala,html,css,scss,sass,xml,json,yaml,yml,md,sh,bat,ps1"

    # Bases de données
    ["Databases"]="db,sqlite,sqlite3,mdb,accdb,fdb"

    # Configuration
    ["Config"]="conf,cfg,ini,yml,yaml,toml,json,xml,properties"

    # Logs
    ["Logs"]="log,out,err"

    # Torrents
    ["Torrents"]="torrent"

    # Installateurs
    ["Installers"]="exe,msi,deb,rpm,apk,dmg,pkg,appimage,flatpak,snap"

    # Autres
    ["Misc"]="tmp,temp,bak,backup,old"
)

# Gestion des arguments
CREATE_DIRS=false
MAX_DEPTH=3
EXCLUDE_PATTERN=""
INCLUDE_PATTERN=""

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
            LOG_FILE="$LOG_DIR/file_organizer.log"
            ERROR_LOG="$LOG_DIR/file_organizer_error.log"
            shift 2
            ;;
        --target-dir)
            TARGET_DIR="$2"
            shift 2
            ;;
        --create-dirs)
            CREATE_DIRS=true
            shift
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

# Fonction de création des répertoires cibles
create_target_directories() {
    if [ "$CREATE_DIRS" = "false" ]; then
        return
    fi

    log "INFO" "Création des répertoires de destination..."

    for category in "${!FILE_TYPES[@]}"; do
        local target_path="$TARGET_DIR/$category"

        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - création du répertoire: $target_path"
        else
            if [ ! -d "$target_path" ]; then
                mkdir -p "$target_path" || {
                    log "ERROR" "Impossible de créer le répertoire: $target_path"
                    continue
                }
                log "SUCCESS" "Répertoire créé: $target_path"
            fi
        fi
    done
}

# Fonction d'organisation des fichiers
organize_files() {
    local total_files=0
    local organized_files=0
    local errors=0

    log "INFO" "Démarrage de l'organisation des fichiers dans: $TARGET_DIR"

    # Créer les répertoires cibles si demandé
    create_target_directories

    # Parcourir tous les fichiers du répertoire
    while IFS= read -r -d '' file; do
        # Ignorer les répertoires
        [ -d "$file" ] && continue

        total_files=$((total_files + 1))

        # Obtenir l'extension du fichier
        local filename=$(basename "$file")
        local extension="${filename##*.}"

        # Si pas d'extension, passer au suivant
        [ "$filename" = "$extension" ] && continue

        # Convertir en minuscules pour la comparaison
        extension=$(echo "$extension" | tr '[:upper:]' '[:lower:]')

        # Vérifier les patterns d'exclusion/inclusion
        if [ -n "$EXCLUDE_PATTERN" ] && [[ "$file" =~ $EXCLUDE_PATTERN ]]; then
            log "INFO" "Fichier exclu par pattern: $file"
            continue
        fi

        if [ -n "$INCLUDE_PATTERN" ] && [[ ! "$file" =~ $INCLUDE_PATTERN ]]; then
            log "INFO" "Fichier non inclus par pattern: $file"
            continue
        fi

        # Trouver la catégorie appropriée
        local target_category=""
        local target_extension=""

        for category in "${!FILE_TYPES[@]}"; do
            # Vérifier si l'extension fait partie de cette catégorie
            if [[ ",${FILE_TYPES[$category]}," =~ ",$extension," ]]; then
                target_category="$category"
                target_extension="$extension"
                break
            fi
        done

        # Si aucune catégorie trouvée, mettre dans "Misc"
        if [ -z "$target_category" ]; then
            target_category="Misc"
        fi

        # Construire le chemin de destination
        local target_path="$TARGET_DIR/$target_category"

        if [ "$DRY_RUN" = "true" ]; then
            log "INFO" "Mode simulation - déplacer: $file -> $target_path/"
            organized_files=$((organized_files + 1))
        else
            # Créer le répertoire cible si nécessaire
            mkdir -p "$target_path" || {
                log "ERROR" "Impossible de créer le répertoire cible: $target_path"
                errors=$((errors + 1))
                continue
            }

            # Déplacer le fichier
            if mv "$file" "$target_path/"; then
                log "SUCCESS" "Déplacé: $filename -> $target_category/"
                organized_files=$((organized_files + 1))
            else
                log "ERROR" "Erreur lors du déplacement: $file"
                errors=$((errors + 1))
            fi
        fi

    done < <(find "$TARGET_DIR" -maxdepth "$MAX_DEPTH" -type f -print0 2>/dev/null)

    # Résumé
    if [ "$DRY_RUN" = "true" ]; then
        log "INFO" "Mode simulation - $organized_files fichiers seraient organisés"
    else
        log "SUCCESS" "Organisation terminée: $organized_files/$total_files fichiers organisés"
        if [ $errors -gt 0 ]; then
            log "WARN" "$errors erreurs rencontrées pendant l'organisation"
        fi
    fi
}

# Fonction de vérification des permissions
check_permissions() {
    if [ ! -w "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit en écriture sur le répertoire: $TARGET_DIR"
        exit 1
    fi

    if [ ! -r "$TARGET_DIR" ]; then
        log "ERROR" "Aucun droit de lecture sur le répertoire: $TARGET_DIR"
        exit 1
    fi
}

# Fonction principale
main() {
    log "INFO" "=== Démarrage de l'organisation ($(date)) ==="

    # Vérifications préliminaires
    check_permissions

    # Organiser les fichiers
    organize_files

    log "SUCCESS" "=== Organisation terminée ($(date)) ==="
}

# Vérifier les dépendances
check_dependencies() {
    local missing_deps=()

    if ! command -v find &> /dev/null; then
        missing_deps+=("find")
    fi

    if ! command -v basename &> /dev/null; then
        missing_deps+=("basename")
    fi

    if [ ${#missing_deps[@]} -ne 0 ]; then
        log "ERROR" "Dépendances manquantes: ${missing_deps[*]}"
        exit 1
    fi
}

# Exécution principale
check_dependencies
main "$@"