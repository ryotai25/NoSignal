# Releasing

## Steps

1. Tag the commit and push the tag:

   ```sh
   git tag v0.3.2
   git push origin v0.3.2
   ```

2. The Release workflow builds NoSignal, signs it with Developer ID, notarizes it, and makes a draft release with `NoSignal.zip`. The draft notes list the commit subjects since the previous tag
3. Edit the notes on GitHub and publish the draft
4. The cask workflow points `Casks/nosignal.rb` in [ryotai25/homebrew-tap](https://github.com/ryotai25/homebrew-tap) at the new zip and pushes it

The version and build number come from the tags (see the Makefile), so no commit bumps `Info.plist`.

To release by hand instead: `make notarize`, then upload `build/NoSignal.zip` and update the cask yourself.

## Secrets

Set these in the NoSignal repository (Settings › Secrets and variables › Actions, or `gh secret set`):

| Secret | What it is |
| --- | --- |
| `DEVELOPER_ID_P12` | The Developer ID Application certificate and its private key, exported from Keychain Access as .p12, base64-encoded |
| `DEVELOPER_ID_P12_PASSWORD` | The password chosen when exporting the .p12 |
| `NOTARY_KEY` | An App Store Connect API key (`AuthKey_XXXXXXXXXX.p8`), its contents as they are |
| `NOTARY_KEY_ID` | The key's Key ID |
| `NOTARY_ISSUER` | The Issuer ID shown above the list of keys |
| `TAP_TOKEN` | A fine-grained personal access token with access to ryotai25/homebrew-tap only and Contents: Read and write |

```sh
base64 -i DeveloperID.p12 | gh secret set DEVELOPER_ID_P12
gh secret set DEVELOPER_ID_P12_PASSWORD
gh secret set NOTARY_KEY < AuthKey_XXXXXXXXXX.p8
gh secret set NOTARY_KEY_ID
gh secret set NOTARY_ISSUER
gh secret set TAP_TOKEN
```

The API key comes from App Store Connect › Users and Access › Integrations › App Store Connect API › Team Keys. The Developer role is enough for notarization. The token expires, so renew `TAP_TOKEN` when the cask workflow starts failing to push.
