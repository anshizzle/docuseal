<h1 align="center" style="border-bottom: none">
  <div>
    E-Sign by ThinkSys
  </div>
</h1>
<h3 align="center">
  Secure digital document signing and processing
</h3>
<p>
E-Sign by ThinkSys is a self-hosted platform that provides secure and efficient digital document signing and processing. Create PDF forms to have them filled and signed online on any device with an easy-to-use, mobile-optimized web tool.
</p>

## Features
- PDF form fields builder (WYSIWYG)
- 12 field types available (Signature, Date, File, Checkbox etc.)
- Multiple submitters per document
- Automated emails via SMTP
- Files storage on disk or AWS S3, Google Storage, Azure Cloud
- Automatic PDF eSignature
- PDF signature verification
- User management
- Mobile-optimized signing
- 7 UI languages with signing available in 14 languages
- API and Webhooks for integrations
- Easy to deploy in minutes
- Company logo and white-label
- User roles
- Automated reminders
- Conditional fields and formulas
- Bulk send with CSV, XLSX spreadsheet import
- SSO / SAML
- Embedded signing form and document form builder

## Deploy

#### Docker

```sh
docker run --name esign -p 3000:3000 -v.:/data docuseal/docuseal
```

By default the docker container uses an SQLite database to store data and configurations. Alternatively, it is possible to use PostgreSQL or MySQL databases by specifying the `DATABASE_URL` env variable.

#### Docker Compose

Run the app under a custom domain over https using docker compose (make sure your DNS points to the server to automatically issue ssl certs with Caddy):
```sh
sudo HOST=your-domain-name.com docker compose up
```

## License

Distributed under the AGPLv3 License. See LICENSE for more information.
