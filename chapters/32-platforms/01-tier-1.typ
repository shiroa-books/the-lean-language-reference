#import "/book.typ": book-page, cross-link, lean-output, example-file, callout
#show: book-page.with(title: "Tier 1")

Tier 1 platforms are those for which Lean is built and tested by our CI infrastructure. Binary releases of Lean are available for these platforms via #cross-link("/chapters/26-build-tools-and-distribution/02-elan.typ")[`elan`]. The Tier 1 platforms are:

- `x86-64` Linux with glibc 2.26+
- `aarch64` Linux with glibc 2.27+
- `aarch64` (Apple Silicon) macOS 14+
- `x86-64` Windows 11 (any version), Windows 10 (version 1903 or higher), Windows Server 2022, Windows Server 2025
