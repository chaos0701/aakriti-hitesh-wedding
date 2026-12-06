# Aakriti & Hitesh — wedding website

Static site for GitHub Pages on **thehiteshaakritiwedding.in**: `index.html`, full-quality scroll frames in `hd/` (1920×1080 WebP, every frame of the 24 fps film), low-res preview frames in `pv/`, the illustrated event frames for phones in `frames/` (the artwork files exactly as supplied, cross-faded by scroll), the background music in `audio/`, `logo.png` as the favicon, and a `CNAME` file holding the domain.

## 1. Publish to GitHub Pages

**With the GitHub CLI**

```bash
gh auth login          # once
./deploy.sh
```

This creates a public repo, pushes the site, turns on Pages from `main` and sets the custom domain.

**Or on github.com**

1. Create a new **public** repository (for example `aakriti-hitesh-wedding`).
2. Choose **uploading an existing file** and drag in everything from this folder, including `hd`, `pv`, `frames` and `CNAME`. Commit.
3. **Settings → Pages**: Source *Deploy from a branch*, branch `main`, folder `/ (root)`. Save.
4. On the same page, under **Custom domain**, enter `thehiteshaakritiwedding.in` and save.

## 2. Point the domain at GitHub (at your registrar's DNS settings)

Remove any existing A / AAAA records on the root domain (`@`) first, for example parking-page records, then add:

| Type  | Host / Name | Value                     |
|-------|-------------|---------------------------|
| A     | @           | 185.199.108.153           |
| A     | @           | 185.199.109.153           |
| A     | @           | 185.199.110.153           |
| A     | @           | 185.199.111.153           |
| AAAA  | @           | 2606:50c0:8000::153       |
| AAAA  | @           | 2606:50c0:8001::153       |
| AAAA  | @           | 2606:50c0:8002::153       |
| AAAA  | @           | 2606:50c0:8003::153       |
| CNAME | www         | `<your-github-username>.github.io` |

The AAAA records are optional but recommended. With the `www` record, www.thehiteshaakritiwedding.in redirects to the main address.

## 3. Turn on HTTPS

DNS can take from a few minutes to a few hours to update. When **Settings → Pages** shows the DNS check as successful, tick **Enforce HTTPS** (GitHub issues the certificate automatically; this can take up to about an hour after DNS works).

Optional but recommended: verify the domain under your GitHub account **Settings → Pages → Add a domain**, so no one else's repository can claim it.

## 4. The invite. and card. copies

GitHub Pages allows one custom domain per repository, so the same site is also published from two more repos, `aakriti-hitesh-wedding-invite` and `aakriti-hitesh-wedding-card`, whose only difference is their `CNAME` file.

- After every push to the main site, run `./deploy-mirrors.sh` to copy the current commit to both (`./deploy-mirrors.sh card` for just one).
- DNS at the registrar, one record per subdomain: `CNAME`, host `invite` (or `card`), value `<your-github-username>.github.io`.
- Once the certificate is issued: `gh api -X PUT repos/<your-github-username>/aakriti-hitesh-wedding-card/pages -F https_enforced=true`
- card.thehiteshaakritiwedding.in is the main site with the bride's family name taken out everywhere (names, parents, RSVP contact, page description, calendar entry). `deploy-mirrors.sh` strips it from `index.html` when it publishes that copy, and refuses to publish if any mention is left. That copy's RSVP also lists a single contact, "Raghuvanshi Family": the script drops the bride's-side contact and renames the groom's-side one, on the page and in the calendar entry. On invite.thehiteshaakritiwedding.in a script in `index.html` names the bride's family first on the blessings card, lists a single RSVP contact (the `data-invite-who` name on the bride's-side contact), on the page and in the calendar entry, and opens phones on `frames/0-invite-bride.webp` ("Aakriti weds Hitesh") instead of `frames/0-invite.webp`.

## Notes

- Keep `hd/`, `pv/` and `frames/` next to `index.html`. Landscape screens stream the frames from `hd/` and `pv/`, nearest the viewer's scroll position first; portrait screens download only the six images in `frames/`, the first one up front and the rest behind it.
- To replace a phone frame, drop the new file into `frames/` under the same name, untouched: no resizing or re-compressing. The order and per-frame crop (`pos`) live in the `FRAMES` list in `index.html`.
- `audio/background.m4a` is the supplied AAC recording moved into an MP4 container without re-encoding (`ffmpeg -i in.aac -c:a copy -bsf:a aac_adtstoasc -movflags +faststart audio/background.m4a`). Music is on by default: it starts with the page where the browser allows it, otherwise on the visitor's first touch, click or key press (browsers block sound before that). The button beside the menu mutes it for that visit.
- To preview locally, run `python3 -m http.server` in this folder and open http://localhost:8000. Double-clicking `index.html` won't load the full-quality frames.
