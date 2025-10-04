# Scripts Bash pour l'Automatisation Administrative

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Bash Version](https://img.shields.io/badge/bash-4.0+-blue.svg)](https://www.gnu.org/software/bash/)

## 📋 Description

Ce projet contient une collection de scripts Bash conçus pour automatiser les tâches administratives courantes sur les systèmes Linux/Unix. Ces scripts facilitent la gestion quotidienne des fichiers, la maintenance système et l'organisation automatique des données.

## 🚀 Fonctionnalités

### Scripts Disponibles

- **`temp_cleaner.sh`** - Nettoie les fichiers temporaires et le cache système
- **`file_organizer.sh`** - Organise automatiquement les fichiers par type et extension
- **`duplicate_finder.sh`** - Identifie et gère les fichiers en double
- **`old_file_compressor.sh`** - Compresse les anciens fichiers pour économiser de l'espace

### Exemples d'Utilisation

- **`weekly_cleanup.sh`** - Script d'exemple pour un nettoyage hebdomadaire automatisé
- **`cron_setup.txt`** - Guide de configuration pour l'automatisation via cron

## 📦 Installation

### Prérequis

- Bash 4.0 ou supérieur
- Système Linux/Unix avec les outils standard (find, awk, grep, etc.)
- Droits d'administration pour certaines opérations

### Installation Rapide

1. Clonez le dépôt :
```bash
git clone <url-du-depot>
cd file-management-scripts
```

2. Rendez les scripts exécutables :
```bash
chmod +x scripts/*.sh examples/*.sh
```

3. Testez l'installation :
```bash
./scripts/temp_cleaner.sh --help
```

## 🎯 Utilisation

### Utilisation Basique

Chaque script peut être exécuté individuellement avec différentes options :

```bash
# Nettoyer les fichiers temporaires
./scripts/temp_cleaner.sh

# Organiser les fichiers dans un répertoire spécifique
./scripts/file_organizer.sh /chemin/vers/dossier

# Trouver les fichiers en double
./scripts/duplicate_finder.sh /chemin/vers/dossier

# Compresser les anciens fichiers
./scripts/old_file_compressor.sh --days 30 /chemin/vers/dossier
```

### Options Avancées

Consultez l'aide de chaque script pour les options détaillées :

```bash
./scripts/temp_cleaner.sh --help
./scripts/file_organizer.sh --help
./scripts/duplicate_finder.sh --help
./scripts/old_file_compressor.sh --help
```

## 📋 Automatisation avec Cron

Pour automatiser l'exécution des scripts, vous pouvez utiliser cron :

```bash
# Éditer la crontab
crontab -e

# Ajouter une ligne pour un nettoyage quotidien à 2h du matin
0 2 * * * /chemin/vers/file-management-scripts/scripts/temp_cleaner.sh

# Ajouter un nettoyage hebdomadaire le dimanche à 3h du matin
0 3 * * 0 /chemin/vers/file-management-scripts/examples/weekly_cleanup.sh
```

Voir `examples/cron_setup.txt` pour plus d'exemples.

## 🔧 Configuration

### Variables d'Environnement

Certains scripts utilisent des variables d'environnement configurables :

- `LOG_DIR` - Répertoire pour les fichiers de log (par défaut : `/var/log/file-management-scripts`)
- `BACKUP_DIR` - Répertoire pour les sauvegardes (par défaut : `~/backups`)
- `DRY_RUN` - Mode simulation (par défaut : false)

### Fichiers de Configuration

Vous pouvez créer des fichiers de configuration locaux pour personnaliser le comportement :

```bash
# Créer un fichier de configuration
cat > ~/.file-management.conf << EOF
LOG_DIR="/var/log/mes-scripts"
BACKUP_DIR="/mnt/backup"
DRY_RUN=false
EOF

# Charger la configuration dans vos scripts
source ~/.file-management.conf
```

## 📚 Documentation

- [Installation détaillée](docs/installation.md)
- [Guide d'utilisation](docs/usage.md)
- [Résolution des problèmes](docs/troubleshooting.md)

## 🤝 Contribution

Les contributions sont les bienvenues ! Merci de lire [CONTRIBUTING.md](CONTRIBUTING.md) pour les détails.

1. Fork le projet
2. Créez votre branche de fonctionnalité (`git checkout -b feature/AmazingFeature`)
3. Committez vos changements (`git commit -m 'Add some AmazingFeature'`)
4. Pushez vers la branche (`git push origin feature/AmazingFeature`)
5. Ouvrez une Pull Request

## 📄 Licence

Ce projet est sous licence MIT - voir le fichier [LICENSE](LICENSE) pour plus de détails.

## 🆘 Support

Si vous rencontrez des problèmes :

1. Consultez la [documentation de résolution des problèmes](docs/troubleshooting.md)
2. Ouvrez une [issue](https://github.com/devakowakou/file-management-scripts/issues)
3. Vérifiez les [exemples](examples/)

## 🔄 Changelog

Voir [CHANGELOG.md](CHANGELOG.md) pour l'historique des versions.

---

**Note** : Ces scripts sont fournis "tels quels". Testez-les toujours dans un environnement de développement avant de les déployer en production.