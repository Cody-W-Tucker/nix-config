{
  name = "backups";
  channel = "stable";
  aspects = a: [
    a.backups
    a.backup-health
  ];
}
