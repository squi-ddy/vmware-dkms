#!/usr/bin/bash

VMWARE_MOD_SRC="/usr/lib/vmware/modules/source"
MODULES=("vmmon" "vmnet")
VERSION="$(vmware -v 2> /dev/null | sed 's/[^0-9]*\([0-9.]*\).*/\1/')"
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

for module in "${MODULES[@]}"; do
    # extract the tar files
    tar xf ${VMWARE_MOD_SRC}/${module}.tar -C /tmp
    # copy the dkms files
    cp ${SCRIPT_DIR}/dkms.conf /tmp/${module}-only/dkms.conf
    # replace PKGNAME and PKGVER in dkms.conf
    sed -i "s/@PKGNAME@/${module}/g" /tmp/${module}-only/dkms.conf
    sed -i "s/@PKGVER@/${VERSION}/g" /tmp/${module}-only/dkms.conf
    # remove the module and any other versions from dkms
    sudo dkms status | grep ${module} | awk -F, '{print $1}' | awk -F/ '{print $1 " " $2}' | while read mod ver; do
        sudo dkms remove -m ${mod} -v ${ver} --all
        sudo rm -rf /usr/src/${mod}-${ver}
    done
    # add the module to dkms
    sudo dkms add /tmp/${module}-only
    # delete the temporary files
    rm -rf /tmp/${module}-only
    # build the module
    sudo dkms install -m ${module} -v ${VERSION}
done
