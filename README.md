# RAW File Extractor Decoder

Convert whitespace-separated hex bytes to binary and join one or more input files in the order given.

Requires Bash, standard Unix utilities, and either `xxd` or Python 3.

```sh
bash raw-file-extractor-decoder.sh -o merged.zip part1.txt part2.txt
```

Each input must contain two-digit hex bytes such as `50 4b 03 04`. Spaces, tabs, and newlines can separate bytes. Choose an output path distinct from the inputs. An existing output is overwritten, and invalid input can leave a partial output.

Run `bash raw-file-extractor-decoder.sh -h` for help.
