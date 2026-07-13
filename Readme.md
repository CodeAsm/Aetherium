# Aetherium

A future project containing a hypervisor and virtualisation code.
No promises.

## Prebuild requirements

base development things, including qemu and optionally gdb.
Now do git submodule things if you want to make a bootable media later:

```sh
git submodule update --init --recursive
```

## How to build

Run:
```sh
make
```

To get more debug information while running, build a full-debug version.
might move this into a verbose mode or something:
```sh
make debug-aetherium CFLAGS+=' -DTEST' 
```

## License

MIT License - See [LICENSE](LICENSE) file for details.

## Ideas

- load images (kinda works now)
- framebuffer overlay
- IO control

https://web.archive.org/web/20260201010321/https://wiki.osdev.org/Creating_a_64-bit_kernel 
