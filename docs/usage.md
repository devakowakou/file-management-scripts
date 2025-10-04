# Guide d'Utilisation

Ce guide explique comment utiliser efficacement les Scripts Bash pour l'Automatisation Administrative dans votre environnement quotidien.

## Vue d'Ensemble

Les scripts offrent quatre fonctionnalités principales :
- **Nettoyage** des fichiers temporaires et du cache système
- **Organisation** automatique des fichiers par type
- **Détection** et gestion des fichiers en double
- **Compression** des anciens fichiers pour économiser de l'espace

## Utilisation de Base

### 1. Nettoyage des Fichiers Temporaires

Le script `temp_cleaner.sh` nettoie automatiquement :
- Les fichiers temporaires dans `/tmp` et `/var/tmp`
- Le cache des paquets système
- Les anciens fichiers de logs

```bash
# Nettoyage basique
./scripts/temp_cleaner.sh

# Mode simulation (recommandé pour les tests)
./scripts/temp_cleaner.sh --dry-run

# Nettoyage avec détails
./scripts/temp_cleaner.sh --verbose

# Nettoyer seulement les fichiers de plus de 7 jours
./scripts/temp_cleaner.sh --older-than 7

# Exclure certains fichiers
./scripts/temp_cleaner.sh --exclude "*.important"
```

### 2. Organisation des Fichiers

Le script `file_organizer.sh` organise automatiquement les fichiers par catégories :
- Images, Vidéos, Audio, Documents
- Archives, Code source, Bases de données
- Configuration, Logs, Torrents, etc.

```bash
# Organiser le répertoire actuel
./scripts/file_organizer.sh

# Organiser un répertoire spécifique
./scripts/file_organizer.sh /chemin/vers/dossier

# Créer automatiquement les répertoires cibles
./scripts/file_organizer.sh --create-dirs /tmp/mes-fichiers

# Limiter la profondeur de recherche
./scripts/file_organizer.sh --max-depth 2 $HOME/Downloads

# Mode simulation
./scripts/file_organizer.sh --dry-run $HOME/Documents
```

### 3. Recherche de Doublons

Le script `duplicate_finder.sh` trouve et gère les fichiers en double selon différents critères.

```bash
# Recherche par taille (rapide)
./scripts/duplicate_finder.sh /chemin/vers/dossier

# Recherche par empreinte numérique (précis mais lent)
./scripts/duplicate_finder.sh --method hash /chemin/vers/dossier

# Recherche par nom seulement
./scripts/duplicate_finder.sh --method name /chemin/vers/dossier

# Lister seulement les doublons (mode par défaut)
./scripts/duplicate_finder.sh --action list $HOME/Documents

# Supprimer automatiquement les doublons (dangereux !)
./scripts/duplicate_finder.sh --action delete --keep-newer $HOME/Documents

# Déplacer les doublons vers un répertoire spécifique
./scripts/duplicate_finder.sh --action move --move-dir /tmp/doublons $HOME/Documents
```

### 4. Compression des Anciens Fichiers

Le script `old_file_compressor.sh` compresse les fichiers anciens pour économiser de l'espace disque.

```bash
# Compresser les fichiers de plus de 30 jours (par défaut)
./scripts/old_file_compressor.sh /chemin/vers/dossier

# Compresser les fichiers de plus de 60 jours
./scripts/old_file_compressor.sh --days 60 $HOME/Documents

# Utiliser la compression bzip2 (meilleur taux mais plus lent)
./scripts/old_file_compressor.sh --compression bzip2 $HOME/Documents

# Supprimer l'original après compression
./scripts/old_file_compressor.sh --remove-original --days 90 $HOME/Documents

# Compresser seulement les gros fichiers
./scripts/old_file_compressor.sh --min-size 10M $HOME/Documents
```

## Utilisation Avancée

### Combinaison des Scripts

Les scripts peuvent être combinés pour des workflows plus complexes :

```bash
# 1. Organiser d'abord les fichiers
./scripts/file_organizer.sh --create-dirs $HOME/Downloads

# 2. Puis rechercher les doublons dans les catégories organisées
./scripts/duplicate_finder.sh --method hash $HOME/Downloads/Images
./scripts/duplicate_finder.sh --method hash $HOME/Downloads/Documents

# 3. Compresser les anciens fichiers organisés
./scripts/old_file_compressor.sh --days 30 $HOME/Downloads/Archives
```

### Automatisation avec Cron

Consultez le fichier `examples/cron_setup.txt` pour des exemples complets d'automatisation.

```bash
# Exemple : nettoyage quotidien à 2h du matin
0 2 * * * /chemin/vers/scripts/temp_cleaner.sh --quiet

# Exemple : organisation hebdomadaire le dimanche
0 3 * * 0 /chemin/vers/scripts/file_organizer.sh --create-dirs --quiet $HOME/Downloads
```

## Configuration Personnalisée

### Variables d'Environnement

Les scripts utilisent plusieurs variables d'environnement configurables :

```bash
# Dans votre shell ou fichier ~/.bashrc
export LOG_DIR="/var/log/file-management-scripts"
export VERBOSE="false"
export DRY_RUN="true"

# Ou créer un fichier de configuration dédié
cat > ~/.file-management.conf << EOF
LOG_DIR="/var/log/file-management-scripts"
VERBOSE="false"
DRY_RUN="true"
BACKUP_DIR="$HOME/backups"
EOF
```

### Fichiers de Configuration Locaux

Pour chaque script, vous pouvez créer des fichiers de configuration locaux :

```bash
# Configuration pour temp_cleaner.sh
cat > ~/.temp_cleaner.conf << EOF
LOG_DIR="/var/log/cleanup"
VERBOSE="true"
EXCLUDE_PATTERN="*.log"
OLDER_THAN="7"
EOF

# Charger la configuration dans le script
source ~/.temp_cleaner.conf
./scripts/temp_cleaner.sh
```

## Cas d'Usage Pratiques

### 1. Maintenance Système Quotidienne

```bash
#!/bin/bash
# Script de maintenance quotidienne

# Nettoyer les fichiers temporaires
./scripts/temp_cleaner.sh --older-than 1

# Nettoyer les paquets système
sudo apt-get autoremove -y
sudo apt-get autoclean

# Nettoyer les anciens fichiers de log
find /var/log -name "*.log" -mtime +3 -delete

echo "Maintenance quotidienne terminée : $(date)"
```

### 2. Organisation des Téléchargements

```bash
#!/bin/bash
# Script d'organisation des téléchargements

# Organiser les nouveaux téléchargements
./scripts/file_organizer.sh --create-dirs --max-depth 1 $HOME/Downloads

# Compresser les anciens téléchargements
./scripts/old_file_compressor.sh --days 30 --remove-original $HOME/Downloads/Archives

# Rechercher les doublons potentiels
./scripts/duplicate_finder.sh --method size --action list $HOME/Downloads
```

### 3. Nettoyage de Développement

```bash
#!/bin/bash
# Script de nettoyage pour environnement de développement

# Nettoyer les fichiers temporaires de développement
find /tmp -name "*.tmp" -mtime +1 -delete
find /tmp -name "*.pyc" -delete
find /tmp -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true

# Organiser les fichiers de projet
./scripts/file_organizer.sh --create-dirs --exclude "*.git" $HOME/Projects

# Compresser les anciens fichiers de sauvegarde
./scripts/old_file_compressor.sh --days 60 --compression gzip $HOME/Projects/backup
```

### 4. Maintenance Serveur Web

```bash
#!/bin/bash
# Script de maintenance pour serveur web

# Nettoyer les logs d'accès anciens
find /var/log/apache2 /var/log/nginx -name "access.log.*" -mtime +30 -delete

# Compresser les logs restants
find /var/log/apache2 /var/log/nginx -name "*.log" -mtime +7 -exec gzip {} \;

# Nettoyer les fichiers de session temporaires
find /tmp -name "sess_*" -mtime +1 -delete

# Rechercher les fichiers en double dans les uploads
./scripts/duplicate_finder.sh --method hash --min-size 1M /var/www/uploads
```

## Bonnes Pratiques

### 1. Sécurité

- **Toujours tester en mode simulation** (`--dry-run`) avant d'exécuter réellement
- **Sauvegarder les données importantes** avant les opérations de nettoyage
- **Vérifier les permissions** avant d'exécuter avec des privilèges élevés
- **Utiliser des chemins absolus** dans les scripts automatisés

### 2. Performance

- **Limiter la profondeur de recherche** avec `--max-depth` pour les gros répertoires
- **Exclure les répertoires inutiles** avec `--exclude`
- **Utiliser des tailles minimales** avec `--min-size` pour éviter les petits fichiers
- **Planifier les tâches lourdes** pendant les heures creuses

### 3. Maintenance

- **Surveiller les fichiers de logs** régulièrement
- **Ajuster les paramètres** selon l'utilisation disque
- **Tester les scripts** après les mises à jour système
- **Sauvegarder la configuration** avant les modifications

### 4. Automatisation

- **Commencer par des fréquences faibles** (hebdomadaire) puis ajuster
- **Utiliser des comptes dédiés** pour les tâches automatisées
- **Configurer les notifications** par email pour les erreurs
- **Documenter les tâches cron** avec des commentaires

## Conseils de Dépannage

### Problèmes Courants

1. **"Permission denied"**
   ```bash
   # Vérifier les permissions
   chmod +x scripts/*.sh
   sudo chown $(whoami) /var/log/file-management-scripts
   ```

2. **"No space left on device"**
   ```bash
   # Vérifier l'utilisation disque
   df -h
   # Nettoyer manuellement si nécessaire
   sudo apt-get autoremove -y
   ```

3. **Scripts échouent silencieusement**
   ```bash
   # Ajouter plus de verbosité
   ./scripts/script.sh --verbose
   # Vérifier les logs
   tail -50 /var/log/file-management-scripts/*.log
   ```

4. **Variables d'environnement non définies**
   ```bash
   # Charger la configuration
   source ~/.file-management.conf
   # Vérifier les variables
   echo $LOG_DIR $VERBOSE
   ```

### Outils de Diagnostic

```bash
# Analyser l'utilisation disque avant/après
df -h

# Lister les gros fichiers
find /chemin -type f -size +100M -exec ls -lh {} \; | head -10

# Vérifier les permissions des fichiers
find /chemin -not -perm -u+r -o -not -perm -u+w

# Analyser les types de fichiers
find /chemin -type f -exec file {} \; | cut -d: -f2 | sort | uniq -c | sort -nr
```

## Ressources Supplémentaires

### Documentation Complète

- **[Installation](installation.md)** : Guide d'installation détaillé
- **[Résolution des Problèmes](troubleshooting.md)** : Solutions aux problèmes courants
- **[Automatisation Cron](examples/cron_setup.txt)** : Configuration avancée avec cron

### Aide en Ligne

```bash
# Afficher l'aide de chaque script
./scripts/temp_cleaner.sh --help
./scripts/file_organizer.sh --help
./scripts/duplicate_finder.sh --help
./scripts/old_file_compressor.sh --help

# Consulter les exemples
cat examples/cron_setup.txt
cat examples/weekly_cleanup.sh
```

### Communauté

- **Signaler un bug** : Ouvrir une issue sur GitHub
- **Demander une fonctionnalité** : Créer une demande d'amélioration
- **Obtenir de l'aide** : Consulter la documentation ou contacter le support

## Conclusion

Les Scripts Bash pour l'Automatisation Administrative offrent un ensemble d'outils puissants pour maintenir votre système organisé et optimisé. En suivant ce guide et en adaptant les scripts à vos besoins spécifiques, vous pouvez considérablement améliorer l'efficacité de votre gestion de fichiers quotidienne.

N'oubliez pas de toujours tester les scripts en mode simulation avant de les déployer en production, et de maintenir des sauvegardes régulières de vos données importantes.