# DuckDNS

**Purpose:** free dynamic DNS. A home connection's public IP changes from time to time;
DuckDNS keeps a fixed hostname pointing at whatever the current IP is.

The hostname itself is deliberately not published in this repo.

## Where it runs

A **cron job on the Proxmox host** runs the update script every 5 minutes:

```text
*/5 * * * * <update script>
```

The script calls DuckDNS's update URL with the domain and token; DuckDNS then sets the name to
the public IP the request came from.

## What uses it

*To be added.*
<!-- TODO(Timur): what does the name point to in practice? -->

## Security notes

- The DuckDNS **token** grants control over the hostname. It lives only in the update script on
  the host and is never committed (this repo is scanned with gitleaks before every commit).
