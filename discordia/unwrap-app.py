import plistlib
import re
import shlex
import shutil
import sys
from pathlib import Path

# What launchd gives apps opened from Finder
DEFAULT_ENVIRONMENT = {"PATH": "/usr/bin:/bin:/usr/sbin:/sbin"}


def wrapper_command(executable: Path) -> list[str] | None:
    """The makeCWrapper invocation that binary wrappers embed as documentation."""
    match = re.search(rb"\nmakeCWrapper (.*?)\n# ", executable.read_bytes(), re.DOTALL)
    return shlex.split(match[1].decode().replace("\\\n", " ")) if match else None


def apply(arguments: list[str], environment: dict[str, str]) -> None:
    arguments = arguments.copy()
    while arguments:
        match arguments.pop(0):
            case "--inherit-argv0":
                pass
            case "--set":
                name, value = arguments.pop(0), arguments.pop(0)
                environment[name] = value
            case "--set-default":
                name, value = arguments.pop(0), arguments.pop(0)
                environment.setdefault(name, value)
            case "--prefix" | "--suffix" as flag:
                name, separator, value = (arguments.pop(0) for _ in range(3))
                current = environment.get(name, DEFAULT_ENVIRONMENT.get(name))
                parts = [value] if current is None else [value, current]
                environment[name] = separator.join(parts if flag == "--prefix" else reversed(parts))
            case unsupported:
                sys.exit(f"unsupported wrapper argument: {unsupported}")


contents = Path(sys.argv[1]) / "Contents"
plist = contents / "Info.plist"
info = plistlib.loads(plist.read_bytes())
main = contents / "MacOS" / info["CFBundleExecutable"]

command = wrapper_command(main)
if command is None:
    sys.exit(f"{main} is not a binary wrapper: does it still need unwrapping?")

environment = info.setdefault("LSEnvironment", {})
while command is not None:
    target, *arguments = command
    apply(arguments, environment)
    real = Path(target)
    command = wrapper_command(real)

main.unlink()
shutil.copy(real, main)
main.with_name(f".{main.name}-wrapped").unlink(missing_ok=True)
plist.unlink()  # may be a symlink into the store
plist.write_bytes(plistlib.dumps(info))
