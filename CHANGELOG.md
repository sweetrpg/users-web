
## 0.11.1 - 2026-12-29

### Documentation
- Drop the private link from the PR template
- Link the org contribution policy


### Fixed
- Lock the translation table
- Show unexpected entitlement value types as text



## 0.11.0 - 2026-12-28

### Added
- Show the caller's roles and entitlements in an Access section



## 0.10.1 - 2026-12-27

### Documentation
- Add the feature work checkpoint pointer


### Fixed
- Name the avatar menu trigger



## 0.10.0 - 2026-11-04

### Added
- Use the standard three-line footer



## 0.9.0 - 2026-11-03

### Added
- Show terms link and accepted version on the profile page
- Serve Prometheus metrics at /metrics



## 0.8.0 - 2026-10-08

### Added
- Embed shared feedback widget in avatar menu


### Fixed
- Make LeafTemplateTests populate I18n before asserting on l10n text
- Unlink buttons stayed disabled regardless of identity count



## 0.7.1 - 2026-10-03

### Fixed
- Decode users-api's actual identities response shape



## 0.7.0 - 2026-09-23

### Added
- Add account settings UI for linked login methods


### Fixed
- Call users-api identities routes under /api prefix



## 0.6.1 - 2026-09-01

### Fixed
- Show field tips only while editing; live char count on bio



## 0.6.0 - 2026-09-01

### Added
- Tabbed friends page, flexible lookup, username on profile



## 0.5.1 - 2026-09-01

### Fixed
- Render Friends as a nav link, not a second brand link



## 0.5.0 - 2026-09-01

### Added
- Friends section - list, requests, send, remove



## 0.4.0 - 2026-08-28

### Added
- Replace enter-edit-mode form with click-to-edit inline fields



## 0.3.0 - 2026-08-28

### Added
- Match the platform's shared nav/footer pattern (avatar-menu, app-switcher, branding)



## 0.2.6 - 2026-08-28

### Fixed
- Call users-api's bare /profile route, not /api/profile



## 0.2.5 - 2026-08-28

### Fixed
- Use shared nav/footer CSS classes so the logo and layout actually render



## 0.2.4 - 2026-08-28

### Fixed
- Respect the shared theme choice instead of always rendering light



## 0.2.3 - 2026-08-28

### Fixed
- Log the actual error when profile fetch fails



## 0.2.2 - 2026-08-28

### Fixed
- Fix base.leaf's unresolved #embed tag and wrong shared CSS path



## 0.2.1 - 2026-08-28

### Fixed
- Add missing Dockerfile so Docker Build can produce an image



## 0.2.0 - 2026-08-25

### Added
- Add self-service profile view/edit page


### Documentation
- Add ArgoCD deployment badge


### Fixed
- Fix cpu resource limit quantity that never matched ArgoCD's applied manifest


## 0.1.0 - 2026-08-14

### Added
- Add Kubernetes manifests for dev and local
- Route generic error status codes to shared-web


## [Unreleased]

### Added
- Repo scaffolding: CI, dependabot, community docs, and AGENTS.md/CLAUDE.md robot guidance
