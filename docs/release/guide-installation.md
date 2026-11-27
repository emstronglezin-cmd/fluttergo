# Guide d'installation

**Projet :** Flutter Go Desktop v0.11.0
**Date :** 27 novembre 2026

---

## Prérequis

Avant d'installer Flutter Go, vous devez avoir :

1. **Flutter SDK** (version 3.x stable) — https://flutter.dev
2. **ADB** (Android SDK Platform Tools) — https://developer.android.com/tools/releases/platform-tools
3. **Un appareil Android** avec le débogage USB activé (Paramètres →
   Options développeur → Débogage USB)

## Installation

### Option A : Installateur (recommandé)

1. Téléchargez `FlutterGo-Setup-0.11.0.exe`
2. Exécutez l'installateur (pas d'administrateur requis — installation
   per-user)
3. L'installateur :
   - Installe dans `%LOCALAPPDATA%\Programs\FlutterGo`
   - Ajoute le dossier au PATH (utilisateur)
   - Crée les raccourcis Menu Démarrer et Bureau
   - Vérifie `fluttergo --version` et `fluttergo_desktop --smoke-test`
4. Ouvrez un **nouveau** terminal (PowerShell ou CMD) et tapez :
   ```
   fluttergo doctor
   ```

### Option B : Portable

1. Téléchargez `FlutterGo-Portable-0.11.0.zip`
2. Extrayez-le où vous voulez
3. Ajoutez le dossier manuellement au PATH, ou utilisez les exécutables
   directement depuis le dossier extrait

## Vérification de l'icône

L'installateur v0.11.0 configure `IconFilename` de manière explicite sur
**tous les raccourcis** (Bureau, Menu Démarrer). Si vous mettez à jour depuis
une version antérieure (v0.10.0 ou inférieure) :

1. Désinstallez l'ancienne version
2. Redémarrez Windows (purge du cache d'icônes)
3. Installez v0.11.0

Si l'ancien logo persiste sur un raccourci : supprimez-le, relancez
l'installateur, et exécutez `ie4uinit.exe -show`.

## Désinstallation

- Paramètres → Applications → Flutter Go → Désinstaller
- Ou : `%LOCALAPPDATA%\Programs\FlutterGo\unins000.exe`
- La désinstallation supprime : fichiers, raccourcis et entrée PATH

## Vérification d'intégrité

```
SHA256SUMS.txt (publié avec chaque release) :
166f0f89...  FlutterGo-Setup-0.11.0.exe
30a23dd5...  FlutterGo-Portable-0.11.0.zip
```

Vérifiez avec PowerShell :
```powershell
Get-FileHash FlutterGo-Setup-0.11.0.exe -Algorithm SHA256
```

## Résolution de problèmes

| Problème | Solution |
|---|---|
| `fluttergo` non reconnu | Ouvrez un NOUVEAU terminal (l'ancien garde le PATH d'avant) |
| Diagnostic : « Flutter non trouvé » | Vérifiez que `flutter` est dans le PATH |
| Diagnostic : « ADB non trouvé » | Installez Android Platform Tools |
| Aucun appareil détecté | Activez le débogage USB sur le téléphone, autorisez le PC |
| SmartScreen bloque l'installateur | « Informations complémentaires » → « Exécuter quand même » (pas de signature de code) |
