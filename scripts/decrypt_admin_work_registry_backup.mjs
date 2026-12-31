import crypto from 'node:crypto';
import fs from 'node:fs';
const key=Buffer.from(process.env.ADMIN_REGISTRY_BACKUP_KEY||'','base64');
if(key.length!==32)throw new Error('ADMIN_REGISTRY_BACKUP_KEY must be base64 for exactly 32 bytes.');
function decryptFile(input,magic,output){
  const bytes=fs.readFileSync(input), header=Buffer.from(magic+'\n');
  if(!bytes.subarray(0,header.length).equals(header))throw new Error('Unexpected encrypted file format: '+input);
  const iv=bytes.subarray(header.length,header.length+12);
  const tag=bytes.subarray(header.length+12,header.length+28);
  const encrypted=bytes.subarray(header.length+28);
  const decipher=crypto.createDecipheriv('aes-256-gcm',key,iv);
  decipher.setAuthTag(tag);
  const plain=Buffer.concat([decipher.update(encrypted),decipher.final()]);
  fs.writeFileSync(output,plain,{flag:'wx'});
  process.stdout.write(output+'\n');
}
decryptFile('admin-work-registry-backup.enc','SEVA-REGISTRY-BACKUP-V1','admin-work-registry-backup.json');
decryptFile('admin-work-registry-review.enc','SEVA-REGISTRY-REPORT-V1','admin-work-registry-review.json');
