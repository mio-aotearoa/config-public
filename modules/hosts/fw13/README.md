# fw13

Windows 11 VM (SR-IOV GPU passthrough, Looking Glass, Scream): see
[`_nixos/windows-vm.md`](./_nixos/windows-vm.md).

## 20261105 dev

```zsh
distrobox-create --name debian -i debian
```

### debian

```zsh
sudo apt install file atuin zoxide build-essential libssl-dev python3
```