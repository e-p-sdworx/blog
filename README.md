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

The Bicep template in `infra/main.bicep` creates an Azure Static Web App on the
Free plan. Free supports custom domains with managed TLS certificates. Azure
lets you switch between Free and Standard from the portal, so this site can be
upgraded later without replacing its hosting resource. See Microsoft's
[hosting plan documentation](https://learn.microsoft.com/en-us/azure/static-web-apps/plans).
Deploy it to an existing resource group:

```sh
az deployment group create \
  --resource-group <resource-group> \
  --template-file infra/main.bicep \
  --parameters staticWebAppName=<globally-unique-name>
```

To provision a custom domain, pass `--parameters customDomainName=www.example.com`.
Add a public TXT record named `_dnsauth.www.example.com` with the deployment's
`customDomainValidationToken` output as its value. After Azure validates the
domain, point a CNAME from `www.example.com` to the `defaultHostname` output.
Azure provisions and renews the TLS certificate. The template does not create
DNS records.

Build the site and deploy its generated files with the Static Web Apps CLI:

```sh
hugo --minify
export SWA_CLI_DEPLOYMENT_TOKEN="$(az staticwebapp secrets list \
  --name <static-web-app-name> \
  --resource-group <resource-group> \
  --query properties.apiKey \
  --output tsv)"
swa deploy public --env production
```

Install the [Static Web Apps CLI](https://azure.github.io/static-web-apps-cli/)
and sign in to Azure before deploying. Keep the deployment token secret. Set
`baseURL` in `hugo.toml` to the custom domain URL when using one.
