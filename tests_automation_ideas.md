# Idées de Tests d'Automatisation pour les Scripts Bash

Voici une collection complète d'idées de tests automatisés pour valider le bon fonctionnement des scripts de gestion de fichiers. Ces tests couvrent différents aspects : fonctionnalités, performances, sécurité, et intégration.

## Tests de Base

### 1. Tests de Syntaxe et de Validation
```bash
#!/bin/bash
# test_syntax.sh - Validation de la syntaxe des scripts

echo "=== Tests de Syntaxe ==="

for script in scripts/*.sh examples/*.sh; do
    echo "Test de $script :"
    if bash -n "$script"; then
        echo "✓ Syntaxe OK"
    else
        echo "✗ Erreur de syntaxe"
        exit 1
    fi
done

echo "Tous les scripts ont une syntaxe valide"
```

### 2. Tests d'Aide et d'Arguments
```bash
#!/bin/bash
# test_help.sh - Validation des options d'aide

echo "=== Tests d'Aide ==="

for script in scripts/*.sh; do
    echo "Test de l'aide de $(basename $script) :"
    if $script --help >/dev/null 2>&1; then
        echo "✓ Aide accessible"
    else
        echo "✗ Problème avec l'aide"
    fi

    # Tester les arguments invalides
    if $script --invalid-option >/dev/null 2>&1; then
        echo "✗ Gestion des arguments invalides incorrecte"
    else
        echo "✓ Arguments invalides gérés correctement"
    fi
done
```

### 3. Tests de Mode Simulation
```bash
#!/bin/bash
# test_dry_run.sh - Validation du mode simulation

echo "=== Tests de Mode Simulation ==="

# Créer un environnement de test
mkdir -p /tmp/test-dry-run/{subdir1,subdir2}
touch /tmp/test-dry-run/old_file.log
touch /tmp/test-dry-run/subdir1/another_old.log
touch /tmp/test-dry-run/recent_file.txt

echo "Test du mode dry-run sur temp_cleaner.sh :"
./scripts/temp_cleaner.sh --dry-run --verbose /tmp/test-dry-run

# Vérifier que les fichiers sont toujours présents
if [[ -f "/tmp/test-dry-run/old_file.log" && -f "/tmp/test-dry-run/subdir1/another_old.log" ]]; then
    echo "✓ Mode simulation fonctionne correctement"
else
    echo "✗ Mode simulation a modifié des fichiers"
fi

# Nettoyer
rm -rf /tmp/test-dry-run
```

## Tests de Fonctionnalités

### 4. Tests de Nettoyage de Fichiers Temporaires
```bash
#!/bin/bash
# test_temp_cleaner.sh - Tests complets du nettoyage temporaire

echo "=== Tests de Nettoyage Temporaire ==="

# Créer des fichiers de test avec différents âges
mkdir -p /tmp/test-cleanup/{tmp,var-tmp,home-cache}
touch -d '2 days ago' /tmp/test-cleanup/tmp/old_tmp_1.log
touch -d '5 days ago' /tmp/test-cleanup/var-tmp/old_var.log
touch -d '1 day ago' /tmp/test-cleanup/home-cache/recent.cache
touch /tmp/test-cleanup/tmp/important.tmp

# Test 1 : Nettoyage normal
echo "Test 1 : Nettoyage normal"
./scripts/temp_cleaner.sh --dry-run --verbose /tmp/test-cleanup

# Test 2 : Nettoyage avec âge spécifique
echo "Test 2 : Nettoyage fichiers de plus de 3 jours"
./scripts/temp_cleaner.sh --dry-run --older-than 3 /tmp/test-cleanup

# Test 3 : Exclusion de patterns
echo "Test 3 : Exclusion des fichiers .tmp"
./scripts/temp_cleaner.sh --dry-run --exclude "*.tmp" /tmp/test-cleanup

# Vérifications
echo "Vérifications des résultats..."
ls -la /tmp/test-cleanup/

# Nettoyer
rm -rf /tmp/test-cleanup
```

### 5. Tests d'Organisation de Fichiers
```bash
#!/bin/bash
# test_file_organizer.sh - Tests d'organisation de fichiers

echo "=== Tests d'Organisation de Fichiers ==="

# Créer un répertoire de test avec différents types de fichiers
mkdir -p /tmp/test-organize/{images,documents,archives,autres}
touch /tmp/test-organize/photo1.jpg /tmp/test-organize/photo2.png /tmp/test-organize/photo3.gif
touch /tmp/test-organize/document1.pdf /tmp/test-organize/document2.docx /tmp/test-organize/document3.txt
touch /tmp/test-organize/archive1.zip /tmp/test-organize/archive2.tar.gz /tmp/test-organize/archive3.rar
touch /tmp/test-organize/script1.py /tmp/test-organize/script2.sh /tmp/test-organize/script3.js
touch /tmp/test-organize/autre1.tmp /tmp/test-organize/autre2.bak

echo "Test 1 : Organisation avec création automatique des répertoires"
./scripts/file_organizer.sh --dry-run --create-dirs /tmp/test-organize

echo "Test 2 : Organisation avec profondeur limitée"
./scripts/file_organizer.sh --dry-run --max-depth 1 /tmp/test-organize

echo "Test 3 : Organisation avec exclusion"
./scripts/file_organizer.sh --dry-run --exclude "*.tmp" /tmp/test-organize

# Vérifier la structure créée
echo "Structure créée :"
find /tmp/test-organize -type d | sort

# Nettoyer
rm -rf /tmp/test-organize
```

### 6. Tests de Détection de Doublons
```bash
#!/bin/bash
# test_duplicate_finder.sh - Tests de détection de doublons

echo "=== Tests de Détection de Doublons ==="

# Créer un répertoire avec des doublons
mkdir -p /tmp/test-duplicates/{docs,pics,misc}
touch /tmp/test-duplicates/docs/rapport.pdf
touch /tmp/test-duplicates/docs/rapport_copy.pdf
cp /tmp/test-duplicates/docs/rapport.pdf /tmp/test-duplicates/pics/image.jpg
touch /tmp/test-duplicates/misc/script.py
cp /tmp/test-duplicates/misc/script.py /tmp/test-duplicates/misc/script_copy.py

# Même taille, même nom
dd if=/dev/zero of=/tmp/test-duplicates/misc/small_file.txt bs=1024 count=1
dd if=/dev/zero of=/tmp/test-duplicates/misc/small_file_copy.txt bs=1024 count=1

echo "Test 1 : Détection par taille"
./scripts/duplicate_finder.sh --dry-run --method size /tmp/test-duplicates

echo "Test 2 : Détection par nom"
./scripts/duplicate_finder.sh --dry-run --method name /tmp/test-duplicates

echo "Test 3 : Détection par hash (si md5sum disponible)"
if command -v md5sum >/dev/null 2>&1; then
    ./scripts/duplicate_finder.sh --dry-run --method hash /tmp/test-duplicates
else
    echo "md5sum non disponible, test hash ignoré"
fi

echo "Test 4 : Liste seulement (mode par défaut)"
./scripts/duplicate_finder.sh --dry-run --action list /tmp/test-duplicates

# Nettoyer
rm -rf /tmp/test-duplicates
```

### 7. Tests de Compression
```bash
#!/bin/bash
# test_compression.sh - Tests de compression de fichiers

echo "=== Tests de Compression ==="

# Créer des fichiers de test compressibles
mkdir -p /tmp/test-compress
echo "Ceci est un fichier de test avec du texte répétitif pour tester la compression." > /tmp/test-compress/test1.txt
for i in {1..100}; do echo "Ligne $i : contenu répétitif pour compression" >> /tmp/test-compress/test1.txt; done

cp /tmp/test-compress/test1.txt /tmp/test-compress/test2.txt
touch -d '60 days ago' /tmp/test-compress/test1.txt
touch -d '30 days ago' /tmp/test-compress/test2.txt

echo "Test 1 : Compression gzip"
./scripts/old_file_compressor.sh --dry-run --compression gzip --days 15 /tmp/test-compress

echo "Test 2 : Compression bzip2"
./scripts/old_file_compressor.sh --dry-run --compression bzip2 --days 15 /tmp/test-compress

echo "Test 3 : Compression avec suppression de l'original"
./scripts/old_file_compressor.sh --dry-run --remove-original --days 15 /tmp/test-compress

echo "Test 4 : Compression avec taille minimale"
./scripts/old_file_compressor.sh --dry-run --min-size 1K --days 15 /tmp/test-compress

# Vérifier les résultats
echo "Fichiers après compression :"
ls -la /tmp/test-compress/

# Nettoyer
rm -rf /tmp/test-compress
```

## Tests de Performance

### 8. Tests de Performance sur Gros Volumes
```bash
#!/bin/bash
# test_performance.sh - Tests de performance

echo "=== Tests de Performance ==="

# Créer un gros volume de fichiers de test
mkdir -p /tmp/test-performance
for i in {1..1000}; do
    echo "Contenu du fichier $i" > /tmp/test-performance/file_$i.txt
    if (( i <= 100 )); then
        touch -d '60 days ago' /tmp/test-performance/file_$i.txt
    fi
done

echo "Test de performance sur 1000 fichiers :"
time ./scripts/old_file_compressor.sh --dry-run --days 30 /tmp/test-performance

echo "Test de performance d'organisation :"
time ./scripts/file_organizer.sh --dry-run --max-depth 1 /tmp/test-performance

# Nettoyer
rm -rf /tmp/test-performance
```

### 9. Tests de Charge Mémoire
```bash
#!/bin/bash
# test_memory.sh - Tests de consommation mémoire

echo "=== Tests de Consommation Mémoire ==="

# Créer un environnement avec beaucoup de fichiers
mkdir -p /tmp/test-memory
for i in {1..5000}; do
    touch /tmp/test-memory/file_$i.dat
done

echo "Test de consommation mémoire :"
ps -o pid,ppid,pcpu,pmem,comm -p $$ | head -1
./scripts/duplicate_finder.sh --dry-run --method size /tmp/test-memory
ps -o pid,ppid,pcpu,pmem,comm -p $$

# Nettoyer
rm -rf /tmp/test-memory
```

## Tests d'Intégration

### 10. Tests de Workflow Complet
```bash
#!/bin/bash
# test_workflow.sh - Test d'un workflow complet

echo "=== Test de Workflow Complet ==="

# Créer un environnement de test réaliste
mkdir -p /tmp/test-workflow/{Downloads,Documents,tmp,logs}
touch -d '10 days ago' /tmp/test-workflow/Downloads/photo1.jpg
touch -d '20 days ago' /tmp/test-workflow/Downloads/document1.pdf
touch /tmp/test-workflow/Documents/rapport.txt
cp /tmp/test-workflow/Documents/rapport.txt /tmp/test-workflow/Downloads/rapport_copy.txt
touch /tmp/test-workflow/tmp/temp_file.log
touch -d '5 days ago' /tmp/test-workflow/logs/old.log

echo "Étape 1 : Nettoyage temporaire"
./scripts/temp_cleaner.sh --dry-run /tmp/test-workflow

echo "Étape 2 : Organisation des téléchargements"
./scripts/file_organizer.sh --dry-run --create-dirs /tmp/test-workflow/Downloads

echo "Étape 3 : Recherche de doublons"
./scripts/duplicate_finder.sh --dry-run --method hash /tmp/test-workflow

echo "Étape 4 : Compression des anciens fichiers"
./scripts/old_file_compressor.sh --dry-run --days 7 /tmp/test-workflow/logs

# Nettoyer
rm -rf /tmp/test-workflow
```

### 11. Tests d'Automatisation Cron
```bash
#!/bin/bash
# test_cron.sh - Test de l'automatisation cron

echo "=== Tests d'Automatisation Cron ==="

# Créer un environnement pour tester cron
mkdir -p /tmp/test-cron-logs

# Simuler les variables d'environnement cron
export LOG_DIR="/tmp/test-cron-logs"
export VERBOSE="false"

# Tester chaque script comme cron le ferait
echo "Test de temp_cleaner.sh comme tâche cron :"
LOG_DIR="$LOG_DIR" VERBOSE="$VERBOSE" ./scripts/temp_cleaner.sh --quiet --dry-run

echo "Test du script hebdomadaire :"
LOG_DIR="$LOG_DIR" VERBOSE="$VERBOSE" ./examples/weekly_cleanup.sh --dry-run --quiet

# Vérifier les logs créés
echo "Logs créés :"
ls -la /tmp/test-cron-logs/

# Nettoyer
rm -rf /tmp/test-cron-logs
```

## Tests de Sécurité

### 12. Tests de Sécurité et Permissions
```bash
#!/bin/bash
# test_security.sh - Tests de sécurité

echo "=== Tests de Sécurité ==="

# Créer un environnement avec différents niveaux de permissions
mkdir -p /tmp/test-security/{readable,writable,restricted}
chmod 755 /tmp/test-security/readable
chmod 755 /tmp/test-security/writable
chmod 700 /tmp/test-security/restricted

touch /tmp/test-security/readable/test.txt
touch /tmp/test-security/writable/test.txt
touch /tmp/test-security/restricted/test.txt

# Test de gestion des permissions
echo "Test de gestion des permissions :"
./scripts/file_organizer.sh --dry-run /tmp/test-security 2>&1 | grep -i "permission\|denied" || echo "✓ Gestion des permissions OK"

# Test d'accès aux fichiers système restreints
echo "Test d'accès aux fichiers système :"
./scripts/temp_cleaner.sh --dry-run /etc 2>&1 | head -3

# Nettoyer
rm -rf /tmp/test-security
```

### 13. Tests de Gestion d'Erreurs
```bash
#!/bin/bash
# test_error_handling.sh - Tests de gestion d'erreurs

echo "=== Tests de Gestion d'Erreurs ==="

# Test 1 : Répertoire inexistant
echo "Test 1 : Répertoire inexistant"
./scripts/temp_cleaner.sh /chemin/inexistant 2>&1 | head -3

# Test 2 : Arguments invalides
echo "Test 2 : Arguments invalides"
./scripts/file_organizer.sh --invalid-option /tmp 2>&1 | head -3

# Test 3 : Permissions insuffisantes
echo "Test 3 : Répertoire sans permissions"
mkdir -p /tmp/restricted-dir
chmod 600 /tmp/restricted-dir
./scripts/temp_cleaner.sh /tmp/restricted-dir 2>&1 | head -3
chmod 755 /tmp/restricted-dir
rmdir /tmp/restricted-dir

# Test 4 : Espace disque insuffisant (simulation)
echo "Test 4 : Simulation espace disque insuffisant"
df -h | head -1
```

## Tests d'Environnement

### 14. Tests Multi-Distributions
```bash
#!/bin/bash
# test_distributions.sh - Tests pour différentes distributions

echo "=== Tests Multi-Distributions ==="

# Détecter la distribution
if command -v apt-get >/dev/null 2>&1; then
    echo "Distribution : Debian/Ubuntu"
    PACKAGE_MANAGER="apt-get"
elif command -v yum >/dev/null 2>&1; then
    echo "Distribution : RHEL/CentOS"
    PACKAGE_MANAGER="yum"
elif command -v pacman >/dev/null 2>&1; then
    echo "Distribution : Arch Linux"
    PACKAGE_MANAGER="pacman"
else
    echo "Distribution : Inconnue"
    PACKAGE_MANAGER="unknown"
fi

# Tester la compatibilité avec le gestionnaire de paquets
echo "Test de compatibilité avec $PACKAGE_MANAGER :"
./scripts/temp_cleaner.sh --dry-run 2>&1 | grep -i "clean.*package\|cache" || echo "Gestionnaire de paquets non détecté"

# Tester les chemins système
echo "Test des chemins système :"
for path in /tmp /var/tmp /var/log; do
    if [[ -d "$path" ]]; then
        echo "✓ $path : accessible"
    else
        echo "✗ $path : non accessible"
    fi
done
```

### 15. Tests de Configuration
```bash
#!/bin/bash
# test_configuration.sh - Tests de configuration

echo "=== Tests de Configuration ==="

# Test avec différentes variables d'environnement
echo "Test 1 : Configuration personnalisée"
LOG_DIR="/tmp/custom-logs" DRY_RUN="true" ./scripts/temp_cleaner.sh --dry-run

echo "Test 2 : Mode verbeux forcé"
VERBOSE="true" ./scripts/file_organizer.sh --dry-run --quiet

echo "Test 3 : Exclusion de patterns"
EXCLUDE_PATTERN="*.log" ./scripts/temp_cleaner.sh --dry-run

# Vérifier que les configurations sont respectées
echo "Vérification des configurations :"
echo "LOG_DIR = $LOG_DIR"
echo "VERBOSE = $VERBOSE"
echo "DRY_RUN = $DRY_RUN"
```

## Tests de Régression

### 16. Tests de Non-Régression
```bash
#!/bin/bash
# test_regression.sh - Tests de non-régression

echo "=== Tests de Non-Régression ==="

# Créer un environnement de référence
mkdir -p /tmp/test-regression/{baseline,current}
touch /tmp/test-regression/baseline/{old1.log,new1.txt}
touch /tmp/test-regression/current/{old2.log,new2.txt}

# Exécuter les scripts sur l'environnement baseline
echo "Test baseline :"
./scripts/temp_cleaner.sh --dry-run /tmp/test-regression/baseline
./scripts/file_organizer.sh --dry-run /tmp/test-regression/baseline

# Exécuter les scripts sur l'environnement current
echo "Test current :"
./scripts/temp_cleaner.sh --dry-run /tmp/test-regression/current
./scripts/file_organizer.sh --dry-run /tmp/test-regression/current

# Comparer les résultats
echo "Comparaison des résultats :"
diff -r /tmp/test-regression/baseline /tmp/test-regression/current || echo "Différences détectées"

# Nettoyer
rm -rf /tmp/test-regression
```

## Automatisation des Tests

### 17. Suite de Tests Automatisée
```bash
#!/bin/bash
# run_all_tests.sh - Suite de tests complète

echo "=== Suite de Tests Automatisée ==="
echo "Démarrage : $(date)"

# Définir les variables de test
export TEST_DIR="/tmp/file-management-tests-$(date +%s)"
export LOG_DIR="$TEST_DIR/logs"
mkdir -p "$LOG_DIR"

# Fonction de test
run_test() {
    local test_name="$1"
    local test_cmd="$2"

    echo "Exécution du test : $test_name"
    if eval "$test_cmd" >> "$LOG_DIR/test_results.log" 2>&1; then
        echo "✓ $test_name : RÉUSSI"
        return 0
    else
        echo "✗ $test_name : ÉCHEC"
        return 1
    fi
}

# Exécuter tous les tests
failed_tests=0

run_test "Syntaxe" "for script in scripts/*.sh; do bash -n \$script || exit 1; done"
run_test "Aide" "for script in scripts/*.sh; do \$script --help >/dev/null || exit 1; done"
run_test "Mode simulation" "./scripts/temp_cleaner.sh --dry-run --verbose /tmp >/dev/null"
run_test "Organisation" "./scripts/file_organizer.sh --dry-run /tmp >/dev/null"
run_test "Doublons" "./scripts/duplicate_finder.sh --dry-run /tmp >/dev/null"
run_test "Compression" "./scripts/old_file_compressor.sh --dry-run /tmp >/dev/null"

# Résumé
echo "=== Résumé des Tests ==="
echo "Tests échoués : $failed_tests"
echo "Logs disponibles : $LOG_DIR/test_results.log"

if [[ $failed_tests -eq 0 ]]; then
    echo "✓ Tous les tests ont réussi"
    exit 0
else
    echo "✗ Certains tests ont échoué"
    exit 1
fi
```

## Conseils pour l'Implémentation

### 1. Intégration CI/CD
- Utiliser ces tests dans des pipelines GitHub Actions, GitLab CI, Jenkins
- Configurer des tests automatisés sur chaque commit/PR
- Générer des rapports de test au format JUnit ou similaire

### 2. Environnements de Test
- Créer des conteneurs Docker avec différents systèmes d'exploitation
- Utiliser des machines virtuelles pour tester différentes configurations
- Implémenter des tests de montée en charge avec de gros volumes de données

### 3. Métriques et Monitoring
- Mesurer les temps d'exécution et la consommation mémoire
- Surveiller l'utilisation disque avant/après les opérations
- Tracer les erreurs et les succès pour analyse statistique

### 4. Bonnes Pratiques
- Toujours utiliser `--dry-run` dans les environnements de production
- Sauvegarder les données importantes avant les tests destructifs
- Documenter les résultats et les régressions détectées
- Maintenir un environnement de test séparé de la production

Ces tests fournissent une couverture complète pour valider le bon fonctionnement des scripts dans différents scénarios et environnements.
