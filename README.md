# droid-hal-udon

Sailfish OS `droid-hal` packaging for the **OnePlus Ace 2 / 11R (`udon`; PHK110, CPH2487; SM8450 / `taro`)**, built on the `mer-hybris` `hybris-23.2` (LineageOS 23.2 / Android 16) base.

Adapted from `sailfishos-sony-pdx246/droid-hal-pdx246` with support for `udon`'s `vendor_dlkm` and `system_dlkm` EROFS module partitions.

## Checkout & Build

Checked out at `$ANDROID_ROOT/rpm` with submodule `dhd` (`mer-hybris/droid-hal-device`).

After building the Android side (`scripts/build-hybris-hal.sh build` from `sailfishos-oneplus-udon`):

```sh
rpm/dhd/helpers/build_packages.sh -d
```

See [sailfishos-oneplus-udon](https://github.com/kernel-t4sk/sailfishos-oneplus-udon) for the full build workflow.
