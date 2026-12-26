# NAS Backups

- Register service data in the owning aspect's NixOS contribution through `nas.backups.sqlite` and, for plain files, Restic's own `services.restic.backups.nas-files.paths`. This directory owns the options, export and backup jobs; don't add a per-service job for data the central job can handle.
- Register live SQLite files with `nas.backups.sqlite` for a consistent export before Restic runs. Never list a live database file as a direct Restic input. Give multiple databases from one service distinct export filenames.
- Declare service-specific exclusions alongside those inputs. If a service prepares a dump, register its unit as both `Requires` and `After` on the shared Restic unit, so a failed dump fails the Restic run that the Restic exporter and the failed-unit alert report.
- Check the NAS's merged `nas.backups.sqlite` and `services.restic.backups.nas-files.paths` entries when coverage changes. Registration proves neither a successful backup nor a working restore.
