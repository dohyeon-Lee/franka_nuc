# Daily use on the NUC

Use this guide after installation and hardware checks. Run only one server at a time.

1. With the on-site operator, check the emergency stop, the payload settings for the installed tools, and the full paths of the arm and gripper. Do not move the robot until you have verified the setup.
2. Check the robot status and FCI in Franka Desk. If no server is running, open the installation directory in a NUC terminal. For an existing installation in `~/dohyeon`, use that directory instead.

```bash
cd ~/dohyeon/franka_nuc
./check_setup.sh
./start_server.sh --check-gripper
```

3. Once the checks pass, start the server manually in the same terminal.

```bash
./start_server.sh
```

Keep this terminal open. Initialization can move the gripper. Approve it only on site, with the full range of finger motion clear. If a server is already running, do not start another one.

4. Confirm that the workstation has finished saving and the collection program has exited. Press **Ctrl+C** in the NUC server terminal. Check for a remaining service or listening ports.

```bash
systemctl is-active dohyeon-controllers.service
ss -lntp | grep -E ':(4242|50051|50052) '
```

The NUC server can stay active after the workstation program exits. Service and port checks alone cannot confirm that the robot has stopped. If you see unexpected motion, follow the on-site emergency stop procedure and do not restart until the cause is resolved.

## Troubleshooting

- **Server already running** — Check the existing server terminal and service.
- **UNAVAILABLE** or **Controller session unavailable** — Find the first error for that session in `control/logs/controllers-*.log`.
- **Stale state** or **communication_constraints_violation** — Stop collection and check real-time communication and controller logs before retrying.
