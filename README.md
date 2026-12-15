# Portfolio on OpenStack: Terraform + Ansible

A personal portfolio and hands-on private-cloud project by Joseph Lozano, an infrastructure and virtualization engineer. Terraform provisions a dedicated OpenStack project and its isolated application infrastructure; Ansible configures nginx and publishes a lightweight static site. The portfolio is original HTML/CSS rather than a running Angular or Node application.

## Contents

- [Architecture and learning goals](#architecture-and-learning-goals)
- [Repository structure](#repository-structure)
- [Reproduce in your own cloud](#reproduce-in-your-own-cloud)
- [Verification and recorded result](#verification-and-recorded-result)
- [Security and limitations](#security-and-limitations)

## Architecture and learning goals

```text
Terraform identity state -> Keystone project + user role assignment
Terraform workload state -> private network + subnet + router -> external network
                          -> security group + port + VM + floating IP
Internet -> router -> legacy nginx HTTPS edge -> HTTP over private network -> new nginx VM
Ansible controller ---------------------------> SSH ----------------------> new VM
```

The legacy edge and router are not provisioned by this repository's Terraform or Ansible. Their existing configuration was updated separately during the author's cutover; the exact private configuration and backups remain outside this public repository.

The two Terraform roots use separate states and scopes. The user and external network already exist. The router and floating IP provide a network path, **not** HTTPS, a domain name, or a functioning web server. The VM uses a configuration drive for cloud-init. Ansible installs nginx and copies the site; it does not provision OpenStack resources.

## Repository structure

| Path | Purpose |
| --- | --- |
| [`site/`](site/) | Accessible, responsive, dependency-free portfolio and smoke test. |
| [`terraform/identity/`](terraform/identity/) | New project and existing user role assignment. |
| [`terraform/workload/`](terraform/workload/) | Project-scoped network, security group, instance and floating IP. |
| [`terraform/README.md`](terraform/README.md) | Detailed variables, state boundaries and workflow. |
| [`ansible/`](ansible/) | YAML inventory example, playbook and nginx template. |
| [`ansible/README.md`](ansible/README.md) | Application configuration and verification. |

## Reproduce in your own cloud

**These instructions create real resources.** Work in a disposable project, review quota, cost, backups and every plan before applying. Never copy production IPs, credentials or state from someone else's lab. Verify TLS for the identity and all catalog endpoints before authenticating; keep the CA and credentials out of Git.

1. Read the [Terraform guide](terraform/README.md). Select a domain, existing user and role, reachable image, keypair, external network and non-overlapping subnet. Verify a trustworthy SSH management path. Pick your controller's `/32` for SSH and an appropriately narrow preview CIDR for HTTP.
2. Initialize the **identity** root, fill a private variable file from its example, and review `terraform plan`; apply only after reviewing the project and role changes. Record the resulting project ID privately.
3. Switch authentication to that **new** project and follow the workload guide. Set endpoint overrides appropriate to your cloud, check `expected_project_id`, and review the plan before applying. Protect both states and saved plans; do not share them or commit them.
4. From a trusted controller, verify the guest SSH host key through an independent channel, prepare a private inventory from the example, and follow the [Ansible guide](ansible/README.md). Serve only site assets; HTTP preview is not encrypted.
5. Verify the VM belongs to the intended project, port and security-group rules, nginx and the HTTP responses. Configure trusted TLS and review DNS/router changes separately before publishing on the internet. Keep a rollback plan for any existing service.

## Verification and recorded result

In the author's lab, a separate Keystone project, project-owned VM and network were created using the two Terraform roots; Ansible configured nginx. The restricted HTTP preview returned 200 for the HTML and stylesheet, nginx's configuration test passed, and a second Ansible run reported zero changes. On 2026-12-15 the existing HTTPS edge was switched to proxy to the new VM; HTTPS HTML and CSS matched this repository, and two of three external probes returned 200 (one returned connection refused). These are point-in-time results, not a guarantee of current reachability or cloud HA.

For local site testing see [`site/README.md`](site/README.md). Run `terraform fmt -check -recursive` and `terraform validate` in each initialized root; run Ansible syntax checks before a deployment. Test actual cloud deployment separately because static validation does not test networking or boot.

## Security and limitations

- In the author's current topology, the legacy VM terminates HTTPS and reverse-proxies to the new VM over **unencrypted HTTP** on the private network. The production site depends on both VMs and their network; neither TLS on the edge nor the Terraform states provide end-to-end encryption or HA. The edge configuration change was made separately from the workload playbook, with a pre-change backup outside nginx's enabled configuration directory. Preserve that backup and the existing site files for rollback. Port 80 and the existing Certbot timer were left in place, but certificate renewal after cutover has not been tested.
- SSH ingress is limited to one supplied IPv4 host; verify guest host keys out of band. Cloud-default egress should be inspected, and IPv6 ingress is not configured.
- State, saved plans, local inventories, private variable files, passwords, tokens and keys must never be published. Local state is unencrypted; use a protected, encrypted and backed-up backend where appropriate.
- `prevent_destroy` on the project and network is a guard while the resource blocks remain in configuration—not a backup and not protection against external deletion. A VM replacement can destroy its root-disk data.
- The author's cloud had a metadata-proxy HTTP/HTTPS mismatch; a config drive allowed this new guest to bootstrap without modifying shared cloud services. The underlying metadata issue remains to be investigated separately.
- The author approved the LinkedIn link, email and phone on the site; résumé, photos and certifications are omitted. GitHub links on the website are intentionally disabled. The design has not yet been visually verified in a browser in the author's environment.
