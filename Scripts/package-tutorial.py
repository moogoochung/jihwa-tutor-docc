"""Package the starter and final Xcode projects from the DocC walkthrough.

  starter = Resources/SourceCode/*.swift, overridden by Resources/TutorialCode/Starter-<Name>.swift
  final   = starter, overridden by the last code panel of each file in lesson order

    python3 package-tutorial.py <doccarchive> <examples-dir> [--upto N]

--upto N stops after lesson N, which is how each lesson's end state can be build-checked.
"""
import json
import sys
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "Sources/JihwaTutor.docc/Resources"


def lessons(archive):
    data = archive / "data"
    overview = json.loads((data / "tutorials/jihwatutortutorials.json").read_text())
    for section in overview["sections"]:
        for chapter in section.get("chapters", []):
            for identifier in chapter["tutorials"]:
                route = overview["references"][identifier]["url"].lstrip("/")
                yield json.loads((data / (route + ".json")).read_text())


def starter_sources():
    sources = {p.name: p.read_bytes() for p in (RES / "SourceCode").glob("*.swift")}
    for p in (RES / "TutorialCode").glob("Starter-*.swift"):
        sources[p.name.removeprefix("Starter-")] = p.read_bytes()
    return sources


def apply_panels(sources, archive, upto=None):
    # Later steps replace an earlier version of the same Xcode file.
    for number, lesson in enumerate(lessons(archive), start=1):
        if upto is not None and number > upto:
            break
        for section in lesson["sections"]:
            for task in section.get("tasks", []):
                for step in task["stepsSection"]:
                    if not step.get("code"):
                        continue
                    file = lesson["references"][step["code"]]
                    name = file["fileName"]
                    if Path(name).name != name or not name.endswith(".swift"):
                        raise ValueError(f"Unexpected Swift file: {name}")
                    sources[name] = ("\n".join(file["content"]).rstrip("\n") + "\n").encode()
    return sources


def write_zip(sources, destination):
    project = {"Sources/" + name: data for name, data in sources.items()}
    project["Info.plist"] = (RES / "SourceCode/Info.plist").read_bytes()
    project["JihwaTutor.xcodeproj/project.pbxproj"] = (ROOT / "Scripts/TutorialProject/project.pbxproj").read_bytes()

    destination.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(destination, "w") as bundle:
        for name, data in sorted(project.items()):
            entry = ZipInfo("JihwaTutor/" + name)
            entry.external_attr = 0o100644 << 16
            bundle.writestr(entry, data, compress_type=ZIP_DEFLATED)


if __name__ == "__main__":
    archive, examples = Path(sys.argv[1]), Path(sys.argv[2])
    if "--upto" in sys.argv:
        upto = int(sys.argv[sys.argv.index("--upto") + 1])
        write_zip(apply_panels(starter_sources(), archive, upto), examples / f"JihwaTutor-Lesson{upto}.zip")
    else:
        write_zip(starter_sources(), examples / "JihwaTutor-Starter.zip")
        write_zip(apply_panels(starter_sources(), archive), examples / "JihwaTutor-Final.zip")
