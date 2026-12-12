#!/usr/bin/env bash
set +e
echo "== FC-DIAG2"
sudo docker exec rokct-sticks-engine sh -c '
d=$(mktemp -d /run/sticks/vm/diag-XXXX); mkdir -p $d/s/job $d/s/work
echo "echo ok" > $d/s/job/command; echo 20 > $d/s/job/timeout
mkfs.ext4 -q -F -E root_owner=0:0 -d $d/s $d/job.ext4 64M
cat > $d/vm.json <<J
{"boot-source":{"kernel_image_path":"/opt/sticks-vm/vmlinux","boot_args":"console=ttyS0 reboot=k panic=1 pci=off quiet init=/sbin/sticks-init"},
"drives":[{"drive_id":"root","path_on_host":"/opt/sticks-vm/rootfs.ext4","is_root_device":true,"is_read_only":true},
{"drive_id":"job","path_on_host":"$d/job.ext4","is_root_device":false,"is_read_only":false}],
"machine-config":{"vcpu_count":1,"mem_size_mib":512,"smt":false},"network-interfaces":[]}
J
chown -R 199999:990 $d
echo "-- as gid 199999:"; timeout 20 setpriv --reuid=199999 --regid=199999 --clear-groups /opt/sticks-vm/firecracker --no-api --config-file $d/vm.json --id d1 2>&1 | grep -iE "error|denied|kvm" | head -3
echo "-- as gid kvm:"; start=$(date +%s%N); timeout 40 setpriv --reuid=199999 --regid=990 --clear-groups /opt/sticks-vm/firecracker --no-api --config-file $d/vm.json --id d2 2>&1 | tail -6; echo ms=$(( ($(date +%s%N)-start)/1000000 ))
debugfs -R "cat /job/stdout" $d/job.ext4 2>/dev/null; debugfs -R "cat /job/code" $d/job.ext4 2>/dev/null
rm -rf $d' 2>&1 | cut -c1-250
