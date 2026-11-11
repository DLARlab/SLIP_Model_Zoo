# XZ byte archives

`xz-1.12.jar` is the unmodified XZ for Java 1.12 binary from Maven Central,
used only for streamed exact-byte artifact compression and restoration.
It is independent of the dynamics, shooting and continuation services.

- Upstream: <https://tukaani.org/xz/java.html>
- Binary: <https://repo.maven.apache.org/maven2/org/tukaani/xz/1.12/xz-1.12.jar>
- License: 0BSD, copied from the upstream `v1.12/COPYING` file to `xz-LICENSE.txt`.
- Bytes: 168792.
- SHA-256: `3e158a87bd73d8afb4b6e8239c013b7d049c48563f45860ce99cd2e448cf4a6b`.

The downloaded binary matched its published Maven SHA-512 checksum on
2026-11-10. `ExactXZBytes_v3` pins the binary SHA-256 and verifies that the
loaded XZ classes come from this file. An external `xz` executable is not
required to restore an archive from MATLAB. Windows execution still needs
an actual Windows conformance run; a portable Java implementation alone is
not a record of that test.
