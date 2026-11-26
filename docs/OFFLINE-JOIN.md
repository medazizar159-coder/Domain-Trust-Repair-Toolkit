# Offline domain join (djoin)

Use when the machine cannot reach the DC during repair (for example, no Safe Mode with Networking).

On the **domain controller**:
```
djoin /provision /domain contoso.local /machine PC01 /savefile C:\odj.txt
```
Copy `odj.txt` to the broken machine (USB). On the **machine**, as local administrator:
```
djoin /requestODJ /loadfile C:\odj.txt /windowspath %windir% /localos
shutdown /r /t 0
```
Delete `odj.txt` afterwards: it contains the machine account secret.

## Last resort: unjoin and rejoin
```powershell
Remove-Computer -UnjoinDomainCredential CONTOSO\admin -WorkgroupName WORKGROUP -Force -Restart
Add-Computer -DomainName contoso.local -Credential CONTOSO\admin -Restart
```
Reset or delete the stale computer object in AD first, and note that local GPO/software dependencies must be re-checked.
