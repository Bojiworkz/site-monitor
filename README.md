# site-monitor

Checks every BojiWorkZ site from **outside** the server, every 5 minutes, using GitHub Actions. It started on 2026-11-15, after all the sites on the VPS were down for about 38 hours (14–15 Nov) and nobody was told.

- **What counts as down:** an address that does not answer with 200–399 within 20 seconds on two tries 30 seconds apart. A certificate with under 10 days left also counts.
- **No false alarms, no silence:** all addresses are checked at the same time, so a dead server is reported in about two minutes. Anything that looks down is checked again from two more GitHub machines, and only what all of them saw is reported. If the check itself breaks, that is reported too. `bash test.sh` proves it.
- **How the owner is told:**
  - The run fails, and GitHub emails the account owner.
  - An issue labelled `site-down` is opened, and updated while the site stays down. That emails him again.
  - The issue closes by itself when everything answers again.
- **The list of sites** is `sites.txt`: public addresses only. Add a line to watch a new site.
- **Why this repository is public:** GitHub Actions is free and unlimited for public repositories, so nothing can be charged. The addresses in it are public already.
- **Last results:** each run's summary on the Actions tab.
- **Note:** GitHub can delay scheduled runs by a few minutes when it is busy, and it pauses schedules in a repository with no commits for 60 days. Add a site or edit this file at least every two months.
