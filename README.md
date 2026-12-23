# Mini-SML

This repository contains my semester project for the Computer Science Senior Design course at Purdue University Northwest.

**Author:** Gunnar Dahl

**Faculty Advisor:** Professor Hairong Zhao

**Semester:** Fall 2026


## Update Logs

| Update File                     | Summary |
| ------------------------------- | ------- |
| [Sept. 17](updates/26_09_17.md) | Made two-pass lexer to group types of characters and then categorize them into specific tokens. |
| [Sept. 24](updates/26_09_24.md) | Added string and comment parsing, switched to byte-level reading, and built a test suite for the lexer. |
| [Oct. 1](updates/26_10_01.md)   | Added number parsing, rewrote parts of lexer to use try-backtrack pattern. |


## Usage

To run immediately, use: `odin run compiler -- <src filepath>`

To build and run separately, first use `odin build compiler`, then use `compiler.exe <src filepath>`


## Debugging

The main entry point of the program is located at `compiler/main.odin`.