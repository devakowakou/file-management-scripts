#!/bin/bash

# Créer la structure du projet
echo "📁 Création de la structure..."

# Créer les dossiers
mkdir -p scripts docs examples .github/ISSUE_TEMPLATE

# Créer les fichiers vides
touch README.md
touch LICENSE
touch CONTRIBUTING.md
touch CHANGELOG.md
touch .gitignore

touch scripts/temp_cleaner.sh
touch scripts/file_organizer.sh
touch scripts/duplicate_finder.sh
touch scripts/old_file_compressor.sh

touch docs/installation.md
touch docs/usage.md
touch docs/troubleshooting.md

touch examples/weekly_cleanup.sh
touch examples/cron_setup.txt

touch .github/ISSUE_TEMPLATE/bug_report.md
touch .github/ISSUE_TEMPLATE/feature_request.md
touch .github/PULL_REQUEST_TEMPLATE.md

# Rendre les scripts exécutables
chmod +x scripts/*.sh
chmod +x examples/*.sh

echo "✅ Structure créée avec succès!"
echo ""
echo "Fichiers créés :"
find . -type f | sort
