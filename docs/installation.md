# Guide d'Installation

Ce guide explique comment installer et configurer les Scripts Bash pour l'Automatisation Administrative.

## Prérequis Système

### Configuration Minimale Requise

- **Système d'exploitation** : Linux/Unix (Ubuntu, Debian, CentOS, Fedora, macOS, etc.)
- **Shell** : Bash 4.0 ou supérieur
- **Espace disque** : 10 MB minimum pour les scripts et logs
- **Mémoire** : 64 MB minimum
- **Outils système** :
  - `find` (package findutils)
  - `awk` (package gawk)
  - `grep` (package grep)
  - `stat` (package coreutils)
  - `basename` (package coreutils)
  - `du` (package coreutils)
  - `file` (package file)
  - `gzip` (package gzip)
  - `md5sum` ou `sha1sum` (package coreutils)

### Vérification des Prérequis

Avant d'installer, vérifiez que votre système répond aux exigences :

```bash
# Vérifier la version de bash
echo $BASH_VERSION

# Vérifier les outils système
which find awk grep stat basename du file gzip md5sum

# Vérifier l'espace disque disponible
df -h

# Vérifier la mémoire disponible
free -h
```

## Installation Automatisée

### Méthode 1 : Installation depuis Git

```bash
# 1. Cloner le dépôt
git clone https://github.com/devakowakou/file-management-scripts.git
cd file-management-scripts

# 2. Rendre les scripts exécutables
chmod +x scripts/*.sh examples/*.sh

# 3. Créer le répertoire de logs
sudo mkdir -p /var/log/file-management-scripts
sudo chown $(whoami) /var/log/file-management-scripts

# 4. Tester l'installation
./scripts/temp_cleaner.sh --help
```

### Méthode 2 : Installation depuis Archive

```bash
# 1. Télécharger l'archive
wget https://github.com/devakowakou/file-management-scripts/archive/main.zip
unzip main.zip
cd file-management-scripts-main

# 2. Suivre les étapes 2-4 de la méthode 1
```

### Méthode 3 : Installation Manuelle

```bash
# 1. Créer le répertoire du projet
mkdir -p ~/scripts/file-management-scripts
cd ~/scripts/file-management-scripts

# 2. Copier les fichiers
# (Copier manuellement tous les fichiers du projet)

# 3. Rendre les scripts exécutables
find scripts examples -name "*.sh" -exec chmod +x {} \;

# 4. Créer le répertoire de logs
sudo mkdir -p /var/log/file-management-scripts
sudo chown $(whoami) /var/log/file-management-scripts
```

## Configuration Post-Installation

### 1. Configuration des Variables d'Environnement

Créez un fichier de configuration pour personnaliser le comportement des scripts :

```bash
# Créer le fichier de configuration
cat > ~/.file-management.conf << 'EOF'
# Configuration des Scripts de Gestion de Fichiers

# Répertoire de logs
LOG_DIR="/var/log/file-management-scripts"

# Répertoire de sauvegarde
BACKUP_DIR="$HOME/backups"

# Mode verbeux par défaut
VERBOSE="false"

# Mode simulation par défaut (sécurité)
DRY_RUN="true"

# Exclure certains patterns de fichiers
EXCLUDE_PATTERNS="*.log,*.tmp,*.temp"

# Configuration spécifique aux scripts
# (sera utilisée par les scripts individuels)
EOF

# Charger la configuration dans votre shell
echo 'source ~/.file-management.conf' >> ~/.bashrc
source ~/.bashrc
```

### 2. Configuration des Permissions

```bash
# S'assurer que les scripts sont exécutables
find scripts examples -name "*.sh" -exec chmod 755 {} \;

# Créer et configurer le répertoire de logs
sudo mkdir -p /var/log/file-management-scripts
sudo chown $(whoami):$(whoami) /var/log/file-management-scripts
chmod 755 /var/log/file-management-scripts

# Créer le répertoire de sauvegarde
mkdir -p $HOME/backups
chmod 700 $HOME/backups
```

### 3. Configuration pour les Utilisateurs Système

Si vous prévoyez d'exécuter les scripts avec des privilèges élevés :

```bash
# Ajouter l'utilisateur au groupe sudo si nécessaire
sudo usermod -aG sudo $(whoami)

# Configurer sudo sans mot de passe pour les commandes spécifiques
sudo visudo -f /etc/sudoers.d/file-management-scripts

# Ajouter :
# devakowakou ALL=(ALL) NOPASSWD: /usr/bin/apt-get, /usr/bin/yum, /usr/bin/pacman
```

## Vérification de l'Installation

### Tests de Base

```bash
# 1. Tester chaque script individuellement
./scripts/temp_cleaner.sh --dry-run --help
./scripts/file_organizer.sh --dry-run --help
./scripts/duplicate_finder.sh --dry-run --help
./scripts/old_file_compressor.sh --dry-run --help

# 2. Tester le script d'exemple
./examples/weekly_cleanup.sh --dry-run --help

# 3. Vérifier la création des logs
ls -la /var/log/file-management-scripts/
```

### Tests de Fonctionnalité

```bash
# Créer des fichiers de test
mkdir -p /tmp/test-cleanup
touch /tmp/test-cleanup/old_file.log
touch /tmp/test-cleanup/recent_file.log

# Tester le nettoyage en mode simulation
./scripts/temp_cleaner.sh --dry-run /tmp/test-cleanup

# Tester l'organisation de fichiers
mkdir -p /tmp/test-organize
echo "test content" > /tmp/test-organize/test.txt
./scripts/file_organizer.sh --dry-run /tmp/test-organize

# Nettoyer les fichiers de test
rm -rf /tmp/test-cleanup /tmp/test-organize
```

### Tests d'Intégration

```bash
# Tester le nettoyage hebdomadaire en simulation
./examples/weekly_cleanup.sh --dry-run --quiet

# Vérifier que les logs sont créés correctement
tail -5 /var/log/file-management-scripts/*.log
```

## Configuration pour Différents Environnements

### Environnement de Développement

```bash
# Configuration plus permissive pour le développement
cat >> ~/.file-management.conf << 'EOF'

# Développement - plus de verbosité
VERBOSE="true"
DRY_RUN="true"

# Exclure les fichiers de développement
EXCLUDE_PATTERNS="*.log,*.tmp,*.pyc,*.pyo,*.class,*.o,node_modules,.git"

# Profondeur de recherche réduite
MAX_DEPTH="3"
EOF
```

### Environnement de Production

```bash
# Configuration plus stricte pour la production
cat >> ~/.file-management.conf << 'EOF'

# Production - moins de verbosité, plus de sécurité
VERBOSE="false"
DRY_RUN="false"

# Nettoyage plus agressif
CLEANUP_DAYS="7"
COMPRESS_DAYS="30"

# Logs centralisés
LOG_DIR="/var/log/file-management-scripts"
EOF

# Configurer la rotation des logs
sudo tee /etc/logrotate.d/file-management-scripts > /dev/null << 'EOF'
/var/log/file-management-scripts/*.log {
    daily
    rotate 30
    compress
    delaycompress
    missingok
    notifempty
    create 644 root root
}
EOF
```

### Environnement Serveur

```bash
# Configuration spécifique aux serveurs
cat >> ~/.file-management.conf << 'EOF'

# Serveur - nettoyage automatique des logs web
WEB_LOGS="/var/log/apache2 /var/log/nginx"
SESSION_FILES="/tmp/sess_*"

# Surveillance de l'espace disque
DISK_THRESHOLD="90"

# Archives dans un répertoire dédié
ARCHIVE_DIR="/var/archives"
EOF

# Créer le répertoire d'archive
sudo mkdir -p /var/archives
sudo chown $(whoami):$(whoami) /var/archives
```

## Résolution des Problèmes d'Installation

### Problème : "Permission denied"

```bash
# Solution : vérifier les permissions
chmod +x scripts/*.sh examples/*.sh
sudo mkdir -p /var/log/file-management-scripts
sudo chown $(whoami) /var/log/file-management-scripts
```

### Problème : "Command not found"

```bash
# Solution : installer les dépendances manquantes
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install findutils gawk grep coreutils file gzip

# CentOS/RHEL
sudo yum install findutils gawk grep coreutils file gzip

# macOS avec Homebrew
brew install findutils gawk grep coreutils file gzip
```

### Problème : "No space left on device"

```bash
# Solution : nettoyer le système avant l'installation
df -h
sudo apt-get autoremove -y
sudo apt-get autoclean
sudo rm -rf /tmp/*
```

### Problème : Variables d'environnement non chargées

```bash
# Solution : vérifier le fichier de configuration
source ~/.file-management.conf

# Vérifier que les variables sont définies
echo $LOG_DIR
echo $VERBOSE

# Ajouter au fichier ~/.bashrc si nécessaire
echo 'source ~/.file-management.conf' >> ~/.bashrc
```

## Mise à Jour de l'Installation

### Mise à Jour depuis Git

```bash
# 1. Sauvegarder la configuration locale
cp ~/.file-management.conf ~/.file-management.conf.backup

# 2. Mettre à jour depuis Git
git pull origin main

# 3. Restaurer la configuration
cp ~/.file-management.conf.backup ~/.file-management.conf

# 4. Rendre les nouveaux scripts exécutables
chmod +x scripts/*.sh examples/*.sh

# 5. Tester la mise à jour
./scripts/temp_cleaner.sh --dry-run
```

### Vérification de l'Intégrité

```bash
# Vérifier que tous les scripts sont présents
ls -la scripts/ examples/

# Vérifier les permissions
find scripts examples -name "*.sh" -exec ls -l {} \;

# Vérifier la syntaxe bash
for script in scripts/*.sh examples/*.sh; do
    bash -n "$script" && echo "$script: OK" || echo "$script: ERREUR"
done
```

## Support et Maintenance

### Logs et Débogage

```bash
# Consulter les logs récents
tail -50 /var/log/file-management-scripts/*.log

# Surveiller l'activité en temps réel
tail -f /var/log/file-management-scripts/temp_cleaner.log

# Vérifier les erreurs système
sudo tail -f /var/log/syslog | grep -i "file-management-scripts"
```

### Maintenance Régulière

```bash
# Nettoyer les anciens logs (mensuel)
find /var/log/file-management-scripts -name "*.log" -mtime +30 -delete

# Vérifier l'espace disque utilisé par les logs
du -sh /var/log/file-management-scripts/

# Sauvegarder la configuration
cp ~/.file-management.conf ~/backups/file-management-scripts-config-$(date +%Y%m%d).conf
```

### Obtenir de l'Aide

```bash
# Afficher l'aide de chaque script
./scripts/temp_cleaner.sh --help
./scripts/file_organizer.sh --help
./scripts/duplicate_finder.sh --help
./scripts/old_file_compressor.sh --help

# Consulter la documentation
cat docs/installation.md
cat docs/usage.md
cat docs/troubleshooting.md

# Signaler un problème
# Ouvrir une issue sur GitHub ou contacter le support
```

## Prochaines Étapes

Une fois l'installation terminée et vérifiée :

1. **Lire le guide d'utilisation** : `docs/usage.md`
2. **Configurer l'automatisation** : voir `examples/cron_setup.txt`
3. **Personnaliser les scripts** selon vos besoins
4. **Tester en production** avec des données non-critiques
5. **Configurer les sauvegardes** régulières de vos données importantes

L'installation est maintenant terminée ! Consultez le guide d'utilisation pour apprendre à utiliser efficacement les scripts.