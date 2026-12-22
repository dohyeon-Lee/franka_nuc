# Franka NUC

> Release candidate. Review [third-party terms](THIRD_PARTY.md) before redistribution. Use a separate checkout and replace the example network and account settings.

Control server for the Franka FR3 and Robotiq 2F-85. Run these commands on the NUC.

## First-time setup

Connect to the internet over Wi-Fi or Ethernet. Follow the [installation guide](docs/install.md) to configure a **new NUC only**.

```bash
cp -n config.example.yaml config.yaml
nano config.yaml
./install.sh --full
```

Finish [RT kernel setup](docs/rt.md) and robot networking, then run `./check_setup.sh`.
A full installation on a fresh NUC has yet to be verified.

## Daily use

Complete the [pre-start checks](docs/use.md) before running `./start_server.sh`.
Keep the terminal open. After collection ends, press **Ctrl+C** in the NUC terminal and [verify shutdown](docs/use.md).

[Build and version reference](docs/reference.md)
