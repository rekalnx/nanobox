# nanobox 📦

> **Run a command in its own root directory on Linux, with one Bash script. Zero Docker. Zero Podman. Zero Daemons.**

Docker is great for production, but it is a lot to install for a quick throwaway script or a build job on a low-resource machine.

`nanobox` is one small Bash script around Linux `unshare`, mount namespaces, and `chroot`. It gives a command its own root directory without a background service or images to download.

It needs Linux, Bash, `unshare` (from util-linux), and root for `nanobox run`.

> ⚠️ **Do not use it for code you do not trust.** Commands run as root and share the network and processes of your machine. See [What it isolates](#-what-it-isolates).

---

## ⚡ Quickstart

```bash
# 1. Download single executable script
curl -O https://raw.githubusercontent.com/rekalnx/nanobox/main/nanobox.sh
chmod +x nanobox.sh
sudo mv nanobox.sh /usr/local/bin/nanobox

# 2. Create a workspace. It starts with empty folders only.
nanobox spawn my-sandbox

# 3. Put programs in it. A static busybox is the easiest way to get a shell
#    (Debian, Ubuntu, Kali: sudo apt install busybox-static).
cp "$(command -v busybox)" ~/.nanobox/my-sandbox/bin/busybox
sudo nanobox run ~/.nanobox/my-sandbox /bin/busybox --install -s /bin

# 4. Run a shell, or one command with its arguments
sudo nanobox run ~/.nanobox/my-sandbox /bin/sh
sudo nanobox run ~/.nanobox/my-sandbox /bin/ls -l /
```

If step 3 says `No such file or directory`, busybox is not installed or is not a static build. A normal build needs libraries that are not in the workspace.

---

## 🔍 What it isolates

| | Separate from your machine? |
|---|---|
| Root directory (`chroot`) | Yes |
| Mounts | Yes |
| Hostname | Yes |
| IPC (shared memory, semaphores) | Yes |
| Processes | No |
| Network | No |
| Users | No, commands run as root |
| CPU and memory limits | None |

A process that is root inside a `chroot` can get out of it. For code you do not trust, use a virtual machine or a tool made for that job.

---

## 🧪 Testing

```bash
bash tests/test_sandbox.sh
```

---

## 📄 License
MIT © [Reihan Valentino (rekalnx)](https://github.com/rekalnx)
