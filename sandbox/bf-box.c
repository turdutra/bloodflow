// bf-box: runs one program that opens other people's files, with as little reach as it can work with.
//
//   bf-box [-r PATH]... [-w FOLDER]... [-g] [-p] [-m MB] [-f MB] [-t CPU_SECONDS] -- program args...
//   bf-box --check
//
//   -r  may be read        -w  may be read and written       -g  may use the graphics card
//   -p  may start other programs                             -m, -f, -t  limits: memory, size of a file, CPU time
//
// The program sees the system's own files, what was named, and nothing else: no network, no signals to
// others, no secrets from the environment. Any user can run this; it needs no privileges.
// BF_SANDBOX=off runs programs without all this. BF_PARSER_MB sets the memory limit when -m is not given,
// and BF_BOX_SEE names more folders with programs, separated by colons.
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/sched.h>
#include <linux/seccomp.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/syscall.h>
#include <unistd.h>

// Spelled out, so that it builds with older kernel headers.
struct rs { uint64_t fs, net, scoped; };
struct pb { uint64_t access; int32_t fd; } __attribute__((packed));
#define EXEC 1ull
#define WRITE_FILE 2ull
#define READ_FILE 4ull
#define READ_DIR 8ull
#define TRUNCATE (1ull << 14)
#define IOCTL_DEV (1ull << 15)
#define REFER (1ull << 13)

static void die(const char *what) { fprintf(stderr, "bf-box: %s: %s\n", what, strerror(errno)); _exit(126); }
static uint64_t handled;

static void allow(int rs, const char *path, uint64_t want, int must) {
  // A name that was swapped for a link must not open what the link points to.
  int fd = open(path, O_PATH | O_CLOEXEC | (must == 2 ? O_NOFOLLOW : 0));
  if (fd < 0) { if (must) die(path); return; }
  struct stat st;
  if (fstat(fd, &st)) die(path);
  if (S_ISLNK(st.st_mode)) { errno = ELOOP; die(path); }
  // A single file only takes the rights that make sense for a file.
  if (!S_ISDIR(st.st_mode)) want &= EXEC | WRITE_FILE | READ_FILE | TRUNCATE | IOCTL_DEV;
  struct pb p = { want & handled, fd };
  if (syscall(SYS_landlock_add_rule, rs, 1, &p, 0)) die(path);
  close(fd);
}

int main(int argc, char **argv) {
  const char *paths[1024]; char kind[1024]; int n = 0, gpu = 0, many = 0, i = 1;
  long mb = 0, fmb = 0, cpu = 0;
  static char *yes[] = { "true", 0 };
  const int check = argc == 2 && !strcmp(argv[1], "--check");
  for (; !check && i < argc && strcmp(argv[i], "--"); i++) {
    if (!strcmp(argv[i], "-p")) { many = 1; continue; }
    if (!strcmp(argv[i], "-g")) { gpu = 1; continue; }
    if (argv[i][0] != '-' || !argv[i][1] || i + 1 >= argc) { errno = EINVAL; die("arguments"); }
    char k = argv[i][1]; const char *v = argv[++i];
    if (k == 'm') mb = atol(v); else if (k == 'f') fmb = atol(v); else if (k == 't') cpu = atol(v);
    else if (strchr("rw", k) && n < 1024) { paths[n] = v; kind[n++] = k; } else { errno = EINVAL; die("arguments"); }
  }
  if (!check && i + 1 >= argc) { errno = EINVAL; die("no program"); }
  char **cmd = check ? yes : argv + i + 1;
  const char *off = getenv("BF_SANDBOX"), *most = getenv("BF_PARSER_MB");
  if (off && !strcmp(off, "off")) {
    if (check) { puts("off"); return 0; }
    execvp(cmd[0], cmd);
    die(cmd[0]);
  }
  if (!mb && most) mb = atol(most);

  struct rlimit none = { 0, 0 };
  setrlimit(RLIMIT_CORE, &none);
  if (mb) { struct rlimit l = { mb << 20, mb << 20 }; if (setrlimit(gpu ? RLIMIT_DATA : RLIMIT_AS, &l)) die("memory limit"); }
  if (fmb) { struct rlimit l = { fmb << 20, fmb << 20 }; if (setrlimit(RLIMIT_FSIZE, &l)) die("file size limit"); }
  if (cpu) { struct rlimit l = { cpu, cpu + 5 }; if (setrlimit(RLIMIT_CPU, &l)) die("time limit"); }
  syscall(SYS_close_range, 3, ~0u, 0);
  if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0)) die("no_new_privs");

  long abi = syscall(SYS_landlock_create_ruleset, 0, 0, 1);
  if (abi < 1) die("this system has no Landlock");
  handled = (1ull << 13) - 1;
  if (abi >= 2) handled |= REFER;
  if (abi >= 3) handled |= TRUNCATE;
  if (abi >= 5) handled |= IOCTL_DEV;
  struct rs a = { handled, abi >= 4 ? 3 : 0, abi >= 6 ? 3 : 0 };
  int rs = syscall(SYS_landlock_create_ruleset, &a, abi >= 6 ? 24 : abi >= 4 ? 16 : 8, 0);
  if (rs < 0) die("Landlock");
  const uint64_t see = EXEC | READ_FILE | READ_DIR;
  static const char *const sys[] = { "/usr", "/lib", "/lib64", "/bin", "/etc/ld.so.cache", "/etc/alternatives", "/etc/fonts", "/etc/localtime", "/var/cache/fontconfig", "/proc", "/sys/devices/system", "/dev/urandom", "/dev/random", "/dev/zero" };
  for (unsigned k = 0; k < sizeof sys / sizeof *sys; k++) allow(rs, sys[k], see, 0);
  // Programs installed in unusual places, such as /opt/calibre: folders separated by colons.
  char *also = getenv("BF_BOX_SEE");
  if (also) for (char *p = strtok(also, ":"); p; p = strtok(0, ":")) allow(rs, p, see, 0);
  allow(rs, "/dev/null", READ_FILE | WRITE_FILE | TRUNCATE, 0);
  if (gpu) {
    // CUDA names its threads through /proc/self/task/N/comm.
    allow(rs, "/proc/self", see | WRITE_FILE | TRUNCATE, 1);
    static const char *const dev[] = { "/dev/nvidia0", "/dev/nvidia1", "/dev/nvidia2", "/dev/nvidia3", "/dev/nvidiactl", "/dev/nvidia-uvm", "/dev/nvidia-uvm-tools", "/dev/nvidia-modeset", "/dev/dri" };
    for (unsigned k = 0; k < sizeof dev / sizeof *dev; k++) allow(rs, dev[k], READ_FILE | WRITE_FILE | READ_DIR | IOCTL_DEV, 0);
  }
  for (int k = 0; k < n; k++) allow(rs, paths[k], kind[k] == 'w' ? handled & ~(EXEC | IOCTL_DEV) : READ_FILE | READ_DIR, 2);
  if (syscall(SYS_landlock_restrict_self, rs, 0)) die("Landlock");
  close(rs);

  // No sockets of any kind, and nothing that reaches into other processes or the kernel's odd corners.
  static const int no[] = { SYS_socketpair, SYS_ptrace, SYS_process_vm_readv, SYS_process_vm_writev, SYS_kcmp, SYS_pidfd_getfd, SYS_pidfd_open,
    SYS_bpf, SYS_perf_event_open, SYS_userfaultfd, SYS_io_uring_setup, SYS_keyctl, SYS_add_key, SYS_request_key, SYS_unshare, SYS_setns, SYS_mount, SYS_umount2, SYS_pivot_root, SYS_chroot,
    // Landlock does not cover owners, modes and attributes.
    SYS_chmod, SYS_fchmodat, 452, SYS_chown, SYS_lchown, SYS_fchownat, SYS_setxattr, SYS_lsetxattr, SYS_removexattr, SYS_lremovexattr };
  struct sock_filter f[24 + 2 * (sizeof no / sizeof *no)]; int k = 0;
#define S(...) f[k++] = (struct sock_filter)__VA_ARGS__
  S(BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, arch)));
#if defined __x86_64__
  S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_X86_64, 1, 0));
#else
  S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, AUDIT_ARCH_AARCH64, 1, 0));
#endif
  S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS));
  S(BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, nr)));
#if defined __x86_64__
  S(BPF_JUMP(BPF_JMP | BPF_JGE | BPF_K, 0x40000000, 0, 1));
  S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_KILL_PROCESS));
#endif
  for (unsigned j = 0; j < sizeof no / sizeof *no; j++) {
    S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, no[j], 0, 1));
    S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EACCES));
  }
  // Threads, but no processes: nothing is left running, and no other program gets started. The flags of
  // clone3 are out of a filter's sight, so it is reported as missing and the C library uses clone.
  if (!many) {
#if defined __x86_64__
    S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_fork, 1, 0));
    S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_vfork, 0, 1));
    S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EACCES));
#endif
    S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_clone3, 0, 1));
    S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | ENOSYS));
    S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_clone, 0, 4));
    S(BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0])));
    S(BPF_JUMP(BPF_JMP | BPF_JSET | BPF_K, CLONE_THREAD, 1, 0));
    S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EACCES));
    S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW));
  }
  // CUDA talks to itself over a Unix socket; nothing else gets a socket at all.
  S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, SYS_socket, 0, 3));
  S(BPF_STMT(BPF_LD | BPF_W | BPF_ABS, offsetof(struct seccomp_data, args[0])));
  S(BPF_JUMP(BPF_JMP | BPF_JEQ | BPF_K, gpu ? 1 : 0xffff, 1, 0));
  S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ERRNO | EACCES));
  S(BPF_STMT(BPF_RET | BPF_K, SECCOMP_RET_ALLOW));
  struct sock_fprog prog = { k, f };
  if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &prog, 0, 0)) die("seccomp");
  if (check) { printf("on (Landlock %ld)\n", abi); return 0; }

  // Keys and passwords live in the environment; a parser needs none of it.
  static const char *const keep[] = { "PATH", "LANG", "TZ", "LD_LIBRARY_PATH", "NVIDIA_VISIBLE_DEVICES", "NVIDIA_DRIVER_CAPABILITIES", "CUDA_VISIBLE_DEVICES" };
  char *env[16]; int e = 0;
  for (unsigned j = 0; j < sizeof keep / sizeof *keep; j++) { char *v = getenv(keep[j]); if (v) { char *x; if (asprintf(&x, "%s=%s", keep[j], v) > 0) env[e++] = x; } }
  // Scratch files go to the first writable folder, as /tmp is out of reach.
  for (int k = 0; k < n; k++) if (kind[k] == 'w') { char *x; if (asprintf(&x, "TMPDIR=%s", paths[k]) > 0) env[e++] = x; break; }
  env[e] = 0;
  execvpe(cmd[0], cmd, env);
  die(cmd[0]);
}
