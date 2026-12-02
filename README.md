# Advent of Code 2026
These are my solutions to advent of code 2026. You can find the majority of my code inside of `src/` folders.


## Run
1. Download zig `0.15.2`. Later and earlier versions won't work. 
At time of writing, you will need to find the download manually link from here https://ziglang.org/download/index.json .
2. Once your setup is done, use `zig build run` inside a given project folder.


## Dependency Licencing Disclosure
The following tools are included in this repository for convienience. It is important to be aware they are not my produced by me, nor do I have control over thier licencing details. They are generally speaking under permissive licences such as MIT licence, and as such they may often be redistributed and modified given approrpiate licencing disclosures. It is your responsibility to check the latest version of their licences before dealing with those softwares. 
Some tooling used inside each subfolder:
- The zig compiler `zig` 
- A 3rd party linter zlint `tool/zlint`
- Zig pretty-printers script `.vscode/lldb_pretty_printers.py`
- Zig standard library documentation `doc/`
- Zig compiler supporting infastructure `lib/`


Generally speaking, the main content of this project is licenced under an MIT licence, as per the `LICENCE` file. Files inside of the `src/` folder may often be assumed as solely my own work.