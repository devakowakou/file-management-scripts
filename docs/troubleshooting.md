# Guide de Résolution des Problèmes

Ce guide vous aide à diagnostiquer et résoudre les problèmes courants rencontrés avec les Scripts Bash pour l'Automatisation Administrative.

## Problèmes Courants

### 1. Erreur "Permission denied"

**Symptômes** :
- `bash: ./scripts/temp_cleaner.sh: Permission denied`
- `chmod: cannot access 'scripts/*.sh': No such file or directory`

**Causes possibles** :
- Scripts non exécutables
- Répertoires sans permissions d'accès
- Système de fichiers monté en lecture seule

**Solutions** :

```bash
# Vérifier et corriger les permissions des scripts
chmod +x scripts/*.sh examples/*.sh

# Vérifier les permissions du répertoire
ls -ld scripts/
chmod 755 scripts/

# Vérifier si le système de fichiers est en lecture seule
mount | grep "ro,"

# Remonter en lecture-écriture si nécessaire
sudo mount -o remount,rw /filesystem
```

### 2. Erreur "Command not found"

**Symptômes** :
- `find: command not found`
- `awk: command not found`
- `gzip: command not found`

**Causes possibles** :
- Dépendances système manquantes
- Variables PATH incorrectes
- Installation incomplète

**Solutions** :

```bash
# Vérifier les outils système requis
which find awk grep stat basename du file gzip md5sum

# Installer les dépendances manquantes sur Ubuntu/Debian
sudo apt-get update
sudo apt-get install findutils gawk grep coreutils file gzip

# Sur CentOS/RHEL
sudo yum install findutils gawk grep coreutils file gzip

# Sur macOS avec Homebrew
brew install findutils gawk grep coreutils file gzip

# Vérifier la variable PATH
echo $PATH
export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"
```

### 3. Erreur "No space left on device"

**Symptômes** :
- `gzip: stdout: No space left on device`
- `mv: cannot create regular file 'target': No space left on device`
- Échec des opérations de compression et déplacement

**Causes possibles** :
- Espace disque insuffisant
- Quotas utilisateur dépassés
- Système de fichiers corrompu

**Solutions** :

```bash
# Vérifier l'utilisation disque
df -h
df -i  # Pour les inodes

# Identifier les gros consommateurs d'espace
du -sh /* | sort -hr | head -10

# Nettoyer les fichiers temporaires manuellement
sudo rm -rf /tmp/*
sudo apt-get autoremove -y
sudo apt-get autoclean

# Vérifier les quotas utilisateur
quota -v

# Vérifier l'intégrité du système de fichiers
sudo fsck /dev/sda1
```

### 4. Erreur "Argument list too long"

**Symptômes** :
- `find: Argument list too long`
- Échec lors du traitement de répertoires avec beaucoup de fichiers

**Causes possibles** :
- Trop de fichiers dans un répertoire
- Limitation système sur la longueur des arguments

**Solutions** :

```bash
# Utiliser find avec -print0 et xargs avec -0
find /chemin/vers/gros/repertoire -type f -print0 | xargs -0 traitement

# Traiter les fichiers par lots
find /chemin -type f | split -l 1000 - fichier_lot_
for lot in fichier_lot_*; do
    xargs -a "$lot" traitement_par_lot
done

# Utiliser une boucle while avec read
find /chemin -type f -print0 | while IFS= read -r -d '' fichier; do
    traitement "$fichier"
done
```

### 5. Scripts échouent silencieusement

**Symptômes** :
- Les scripts se terminent sans erreur visible
- Aucune action ne semble être effectuée
- Les logs sont vides ou absents

**Causes possibles** :
- Mode silencieux activé
- Redirections incorrectes
- Variables d'environnement non définies

**Solutions** :

```bash
# Forcer le mode verbeux
./scripts/temp_cleaner.sh --verbose

# Vérifier les redirections
./scripts/temp_cleaner.sh 2>&1 | tee sortie.log

# Vérifier les variables d'environnement
echo "LOG_DIR=$LOG_DIR"
echo "VERBOSE=$VERBOSE"
echo "DRY_RUN=$DRY_RUN"

# Vérifier les logs
tail -50 /var/log/file-management-scripts/*.log

# Tester avec un environnement minimal
env -i PATH="$PATH" ./scripts/temp_cleaner.sh --verbose
```

### 6. Erreur "Operation not permitted"

**Symptômes** :
- `sudo: unable to execute ./scripts/temp_cleaner.sh: Operation not permitted`
- Échec des opérations nécessitant des privilèges

**Causes possibles** :
- SELinux/AppArmor bloque l'exécution
- Restrictions sudo mal configurées
- Système en mode sécurisé

**Solutions** :

```bash
# Vérifier le statut SELinux
sestatus
sudo setenforce 0  # Temporairement désactiver

# Vérifier AppArmor
sudo aa-status
sudo aa-complain /usr/bin/sudo

# Configurer sudo correctement
sudo visudo
# Ajouter : username ALL=(ALL) NOPASSWD: /chemin/vers/scripts/*.sh

# Tester avec un utilisateur privilégié
sudo -u root ./scripts/temp_cleaner.sh
```

## Problèmes Spécifiques aux Scripts

### Problèmes avec temp_cleaner.sh

**Problème** : "apt-get: command not found"
```bash
# Solution : utiliser le gestionnaire de paquets approprié
# Pour yum :
sudo yum autoremove -y && sudo yum clean all

# Pour pacman :
sudo pacman -Sc --noconfirm

# Pour apk (Alpine) :
sudo apk cache clean
```

**Problème** : Les fichiers temporaires ne sont pas supprimés
```bash
# Vérifier les permissions des répertoires temporaires
ls -ld /tmp /var/tmp

# Nettoyer manuellement si nécessaire
sudo find /tmp -type f -mtime +1 -delete
```

### Problèmes avec file_organizer.sh

**Problème** : "mv: cannot move 'file' to 'directory': Permission denied"
```bash
# Vérifier les permissions du répertoire cible
ls -ld /chemin/vers/destination

# Créer le répertoire cible manuellement
mkdir -p /chemin/vers/destination
chmod 755 /chemin/vers/destination
```

**Problème** : Les fichiers ne sont pas organisés correctement
```bash
# Vérifier la détection des extensions
./scripts/file_organizer.sh --dry-run --verbose /chemin

# Tester avec un fichier de test
touch test.txt test.jpg
./scripts/file_organizer.sh --dry-run test.*
rm test.*
```

### Problèmes avec duplicate_finder.sh

**Problème** : Recherche par hash très lente
```bash
# Utiliser la méthode par taille pour les gros volumes
./scripts/duplicate_finder.sh --method size --max-depth 3 /gros/repertoire

# Limiter la taille des fichiers analysés
./scripts/duplicate_finder.sh --method hash --min-size 1M /repertoire
```

**Problème** : "stat: command not found"
```bash
# Installer stat ou utiliser ls
# Sur systèmes sans stat :
./scripts/duplicate_finder.sh --method size /repertoire
```

### Problèmes avec old_file_compressor.sh

**Problème** : "gzip: stdout: Broken pipe"
```bash
# Utiliser une compression plus sûre
./scripts/old_file_compressor.sh --compression gzip /repertoire

# Éviter les pipes complexes
./scripts/old_file_compressor.sh --dry-run /repertoire
```

**Problème** : Compression échoue sur certains fichiers
```bash
# Vérifier les permissions de lecture
find /repertoire -not -perm -u+r

# Tester la compression manuellement
gzip -c /chemin/vers/fichier > /tmp/test.gz && rm /tmp/test.gz
```

## Outils de Diagnostic

### 1. Analyse Système

```bash
# Informations système complètes
uname -a
cat /etc/os-release
df -h
free -h

# Processus en cours
ps aux | grep file-management-scripts

# Utilisation disque par répertoire
du -sh /var/log/file-management-scripts/
du -sh /tmp/
du -sh $HOME/.cache/
```

### 2. Analyse des Scripts

```bash
# Vérifier la syntaxe bash
for script in scripts/*.sh examples/*.sh; do
    echo "Vérification de $script :"
    bash -n "$script" && echo "✓ Syntaxe OK" || echo "✗ Erreur de syntaxe"
done

# Tester l'exécution sans risque
for script in scripts/*.sh; do
    echo "Test de $script :"
    timeout 10s "$script" --dry-run --help >/dev/null 2>&1 && echo "✓ Exécution OK" || echo "✗ Problème d'exécution"
done
```

### 3. Analyse des Logs

```bash
# Consulter les logs récents
tail -100 /var/log/file-management-scripts/*.log

# Rechercher les erreurs
grep -i "error\|failed\|denied" /var/log/file-management-scripts/*.log

# Statistiques des logs
wc -l /var/log/file-management-scripts/*.log

# Rotation des logs si nécessaire
find /var/log/file-management-scripts -name "*.log" -mtime +30 -delete
```

### 4. Analyse des Permissions

```bash
# Vérifier les permissions des scripts
find scripts examples -name "*.sh" -exec ls -l {} \;

# Vérifier les permissions des répertoires
ls -ld /tmp /var/tmp /var/log /var/cache

# Trouver les fichiers sans permissions
find /chemin -type f ! -perm -u+r

# Vérifier les ACL
getfacl /chemin/vers/fichier
```

## Stratégies de Dépannage Avancées

### 1. Mode Debug Complet

```bash
# Activer le debug bash
set -x  # Afficher toutes les commandes exécutées

# Exécuter le script avec debug
bash -x ./scripts/temp_cleaner.sh --dry-run

# Rediriger le debug vers un fichier
bash -x ./scripts/temp_cleaner.sh --dry-run 2>&1 | tee debug.log
```

### 2. Test d'Environnement Minimal

```bash
# Tester dans un environnement contrôlé
mkdir -p /tmp/test-scripts
cp scripts/temp_cleaner.sh /tmp/test-scripts/
cd /tmp/test-scripts

# Créer des fichiers de test
mkdir -p test-tmp test-cache
touch test-tmp/old_file.log test-cache/cache.dat

# Tester en environnement isolé
LOG_DIR="/tmp/test-logs" ./temp_cleaner.sh --dry-run --verbose

# Nettoyer
rm -rf /tmp/test-scripts
```

### 3. Analyse des Dépendances

```bash
# Lister toutes les commandes externes utilisées
grep -r "^\s*[a-zA-Z_][a-zA-Z0-9_]*(" scripts/ | grep -v "echo\|local\|return" | sort | uniq

# Vérifier chaque dépendance
for cmd in find awk grep stat basename du file gzip md5sum; do
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "✓ $cmd : $(which $cmd)"
    else
        echo "✗ $cmd : NON TROUVÉ"
    fi
done
```

## Support et Ressources

### 1. Collecte d'Informations pour le Support

```bash
# Créer un rapport de diagnostic
cat > diagnostic_report.txt << EOF
=== RAPPORT DE DIAGNOSTIC ===
Date: $(date)
Système: $(uname -a)
Distribution: $(cat /etc/os-release 2>/dev/null | head -5)

=== UTILISATION DISQUE ===
$(df -h)

=== PERMISSIONS ===
$(ls -ld scripts/ /var/log/file-management-scripts 2>/dev/null)

=== DERNIÈRES ERREURS ===
$(tail -20 /var/log/file-management-scripts/*.log 2>/dev/null)

=== TESTS DE BASE ===
$(for script in scripts/*.sh; do echo "Test $script:"; bash -n "$script" && echo "Syntaxe OK" || echo "Erreur de syntaxe"; done)

EOF

echo "Rapport créé : diagnostic_report.txt"
```

### 2. Ressources en Ligne

- **Documentation officielle** : `docs/`
- **Exemples d'utilisation** : `examples/`
- **Communauté** : GitHub Issues
- **Manuel bash** : `man bash`
- **Manuel des commandes** : `man find`, `man awk`, etc.

### 3. Support Professionnel

Si les problèmes persistent :

1. **Vérifiez la documentation** : `docs/installation.md`, `docs/usage.md`
2. **Consultez les exemples** : `examples/`
3. **Recherchez dans les logs** : `/var/log/file-management-scripts/`
4. **Testez en environnement de développement** d'abord
5. **Signalez le problème** avec un rapport de diagnostic complet

## Prévention des Problèmes

### 1. Bonnes Pratiques d'Installation

```bash
# Toujours vérifier après installation
./scripts/temp_cleaner.sh --dry-run --help
ls -la /var/log/file-management-scripts/

# Sauvegarder la configuration
cp ~/.file-management.conf ~/.file-management.conf.backup.$(date +%Y%m%d)
```

### 2. Maintenance Régulière

```bash
# Vérifier les scripts périodiquement
find scripts/ -name "*.sh" -exec bash -n {} \;

# Surveiller l'espace disque
df -h | awk 'NR==2 {if(+ $5 > 80) print "Attention: "$5" utilisé sur "$1}'

# Vérifier les logs pour les erreurs
grep -r "ERROR" /var/log/file-management-scripts/ | tail -5
```

### 3. Tests Avant Déploiement

```bash
# Créer un environnement de test
mkdir -p /tmp/test-deployment
cp -r scripts/ examples/ /tmp/test-deployment/

# Tester tous les scripts
cd /tmp/test-deployment
for script in scripts/*.sh; do
    echo "Test de $(basename $script) :"
    $script --dry-run --help >/dev/null && echo "✓ OK" || echo "✗ ÉCHEC"
done

# Nettoyer
rm -rf /tmp/test-deployment
```

## Conclusion

La plupart des problèmes peuvent être résolus en suivant méthodiquement les étapes de diagnostic et en appliquant les solutions appropriées. N'oubliez pas de toujours sauvegarder vos données importantes avant d'effectuer des opérations de nettoyage ou de modification.

Si un problème persiste malgré toutes les tentatives de résolution, collectez un rapport de diagnostic complet et consultez la communauté ou le support technique.