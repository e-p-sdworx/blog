# A Small Blog

This site uses Hugo and a small set of custom templates. It does not use a theme
or JavaScript.

## Add an article

1. Create a post with `hugo new content posts/my-article.md`.
2. Edit the new file in `content/posts/`. Set its title and date, write the
   article in Markdown, and set `draft` to `false` when it is ready to publish.
3. Preview the site with `hugo server`.
4. Commit and push the article.

Hugo omits posts marked as drafts from normal builds.

## Build a signed release

Create and push an annotated, signed tag such as `v1.0.0`. GitHub Actions checks
that GitHub verifies the tag signature, builds the site, and uploads the
generated files as the `blog-site` workflow artifact. The signing key must be
registered with GitHub for signature verification.

Update `baseURL` in `hugo.toml` to the site's public URL before building for
deployment.

## Provision and deploy to Azure

The Bicep template in `infra/main.bicep` creates an Azure Storage account with
static website hosting. To use a custom domain over HTTPS, it can also create an
Azure Front Door Standard profile with a Microsoft-managed certificate.
Deploy it to an existing resource group:

```sh
az deployment group create \
  --resource-group <resource-group> \
  --template-file infra/main.bicep \
  --parameters storageAccountName=<globally-unique-name> \
  --parameters customDomainName=www.example.com
```

Use a custom subdomain, for example `www.example.com`. For a custom domain, use
the deployment outputs to add the TXT record named
`customDomainValidationDnsTxtRecordName` with value
`customDomainValidationDnsTxtRecordValue` to your public DNS zone. Add a CNAME
from the custom hostname to `frontDoorEndpointHostName`. Azure validates the
domain and provisions its managed certificate after DNS propagates. The custom
domain must be a hostname under a domain you control. DNS records are not
created by this template.

Build the site with `hugo --minify`, then upload the generated `public/` files
to the storage account's `$web` container:

```sh
az storage blob upload-batch \
  --account-name <storage-account-name> \
  --destination '$web' \
  --source public \
  --auth-mode login
```

The account used for upload needs the Azure `Storage Blob Data Contributor` role
on the storage account.

Set `baseURL` in `hugo.toml` to `https://www.example.com/` when using a custom
domain.
