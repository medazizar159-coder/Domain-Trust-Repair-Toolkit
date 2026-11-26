# Common root causes

| Cause | Symptom | Prevention |
|-------|---------|------------|
| Snapshot/checkpoint restored | Fails right after reverting a VM | Do not revert domain-joined VMs; or reset the machine password afterwards |
| Machine offline > 30 days | Password rotated while it was away | Keep long-lived laptops connected, or disable rotation by policy only where justified |
| Sysprep / cloning of a joined machine | Duplicate SID/identity | Always generalize reference images before they join the domain |
| Wrong DNS on the client | "Domain not found" | Clients use the DC as the only DNS server |
| Clock skew > 5 min | Kerberos errors | Sync with the PDC emulator (`w32tm /resync`) |
