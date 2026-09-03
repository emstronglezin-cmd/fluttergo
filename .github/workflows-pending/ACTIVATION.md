# Activation des workflows CI / Release

Les workflows GitHub Actions sont prêts mais n'ont pas pu être poussés dans
`.github/workflows/` : le Personal Access Token utilisé pour ce push n'a que
le scope `repo` — GitHub exige le scope `workflow` pour créer/modifier des
fichiers de workflow.

Erreur exacte rencontrée :

```
! [remote rejected] main -> main (refusing to allow a Personal Access Token
to create or update workflow `.github/workflows/ci.yml` without `workflow` scope)
```

## Activation (2 minutes, une seule fois)

Option A — depuis votre PC avec un token possédant le scope `workflow` :

```bash
git clone https://github.com/emstronglezin-cmd/fluttergo.git
cd fluttergo
git mv .github/workflows-pending/ci.yml .github/workflows/ci.yml
git mv .github/workflows-pending/release.yml .github/workflows/release.yml
git commit -m "ci: activate CI and release workflows"
git push
```

Option B — directement dans l'interface web GitHub :

1. Ouvrir `.github/workflows-pending/ci.yml` → copier le contenu
2. « Add file » → « Create new file » → `.github/workflows/ci.yml` → coller → commit
3. Répéter pour `release.yml`
4. Supprimer le dossier `workflows-pending`

## Après activation

- Chaque push déclenche la CI (build Windows complet + installateur Inno Setup
  + vérification install/uninstall silencieuse + artefacts téléchargeables).
- Pour publier la première release installable :

```bash
git tag v0.8.0
git push origin v0.8.0
```

→ produit `FlutterGo-Setup-0.8.0.exe` + `FlutterGo-Portable-0.8.0.zip` +
`SHA256SUMS.txt` sur la page Releases.
