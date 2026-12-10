# AMRsearch

## About

AMRsearch is the primary tool used by Pathogenwatch to genotype and infer antimicrobial resistance phenotypes from assembled microbial
genomes.
For each supported species an in-house library of genotypes and inferred phenotypes has been curated in collaboration
with community experts.

Inferred resistance phenotypes are based on the presence of both resistance genes and mutations.
Paarsnp predictions allow for more than one SNP or gene to be required to confer resistance, as well as suppressors.
Resistance can also be classed as "Intermediate" or "Resistant" (i.e "S/I/R").

## Quick start

### Using prebuilt Docker images

These commands use the public `pathogensurveillance/amrsearch` repository on Docker Hub.
Run them from the directory containing `my_typhi_genome.fa`.
The full image takes a taxonomy code through `-s`. The Typhi image sets `TAXID=90370` and supplies `-s` automatically.

```shell
docker run --rm -v "$PWD:/data" pathogensurveillance/amrsearch:3.2.1_0.0.24 -i my_typhi_genome.fa -s 90370
docker run --rm -v "$PWD:/data" pathogensurveillance/amrsearch:3.2.1_0.0.24_90370 -i my_typhi_genome.fa
```

### Building one Docker image

Building from source checks out the public AMR library submodule directly into `libraries/`.
The Docker build uses BuildKit and downloads BLAST and Maven dependencies.

```shell
git clone --recurse-submodules https://github.com/pathogenwatch-oss/amr-search.git
cd amr-search
docker build -t amrsearch .
cd ~/path/to/my/genomes
docker run --rm -v "$PWD:/data" amrsearch -i my_typhi_genome.fa -s 90370
```

### Building all the images

From the source checkout, run `./build.sh` to build the full image and one image per species code in the public AMR library.
The full image includes all schemes and leaves `TAXID` empty. Species images include their own scheme and set `TAXID` to the corresponding code.
These images reuse the Maven build layer when the source and libraries are unchanged.

The default repository is `pathogensurveillance/amrsearch`. The script combines the application version from `pom.xml` with the public AMR library's Git tag or, for an untagged commit, its short commit hash. For example, the full image has tag `3.2.1_0.0.24` and the Typhi image has tag `3.2.1_0.0.24_90370`.

Use `--image-base` with a repository name without a tag to build under your own namespace. To publish the images, sign in to the registry with write access and add `--push`. The script pushes after all builds succeed.

```shell
./build.sh --image-base my-org/amrsearch
./build.sh --image-base registry.example.com:5000/my-team/amrsearch --push
```

## Useful Links

[Current Species](#current-species)

[Getting Started](#in-depth)

[Building With Docker](#building-one-docker-image)

[Building Without Docker](#from-scratch)

[Output Format](#output-format)

[Extending the AMR databases](#extending-amrsearch)

[Contributing data to AMRsearch](#contributing-to-amrsearch)

## Current Species

The public AMR library provides the following schemes and species-specific image tags.

| Species                      | NCBI Code |
|------------------------------|-----------|
| _Neisseria gonorrhoeae_      | 485       |
| _Staphylococcus aureus_      | 1280      |
| _Salmonella_ Typhi           | 90370     |
| _Streptococcus pneumoniae_   | 1313      |
| _Klebsiella_                 | 570       |
| _Klebsiella pneumoniae_      | 573       |
| _Enterococcus faecium_       | 1352      |
| _Candida auris_              | 498019    |
| _Vibrio cholerae_            | 666       |
| _Campylobacter_              | 194       |

## In depth

### From Scratch

To build and run AMRsearch without Docker, install Git, Maven, a JDK (the Docker build uses JDK 21), and NCBI BLAST+.
Make sure `makeblastdb` and `blastn` are on `PATH` and initialise the public AMR library submodule.

```shell
mvn clean verify
cp resources/taxid.map build/databases/
```

Run those commands from the repository root. Maven builds `build/paarsnp.jar` and runs the library builder to populate `build/databases`.

### Running with Docker

Run AMRsearch on a single Salmonella _Typhi_ FASTA file in the local directory. The command writes
`{assembly}_paarsnp.jsn` beside the input file.

`docker run --rm -v "$PWD:/data" amrsearch -i assembly.fa -s 90370`

To run AMRsearch on all FASTA files in the local directory, with an output file for each one:

`docker run --rm -v "$PWD:/data" amrsearch -i . -s 90370`

To supply multiple taxonomy codes, use `-s` for each and put the preferred code first. AMRsearch selects the first code that maps to an installed scheme.

`docker run --rm -v "$PWD:/data" amrsearch -i . -s 573 -s 570`

If the FASTA folder is in a different directory you can mount it to docker as below.

`docker run --rm -v /full/path/to/FASTAS/:/data amrsearch -i . -s 90370`

`/data` is the container's working directory. Pass AMRsearch's `-i` after the image name.

To get the results to STDOUT rather than file:

`docker run --rm -v "$PWD:/data" amrsearch -i assembly.fa -s 90370 -o`

AMRsearch writes one compact JSON record per line to standard output.

### Running Directly

Run these commands from the repository root after building with Maven.

```shell
java -jar build/paarsnp.jar
java -jar build/paarsnp.jar -d build/databases -i saureus_assembly.fa -s 1280
```

### Output Format

AMRsearch returns JSON. The `resistanceProfile` field lists each antimicrobial's predicted state and the associated determinants and rules. The `acquired` and `variants` fields summarise detected genes and variants. Detailed BLAST results are in `matches`, and the `library` field identifies the scheme used.

See the [example JSON output](examples/s_aureus_paarsnp.jsn).

### Extending AMRsearch

To use your own AMR libraries, start with the files in the [libraries directory](libraries).

Each species has a plain text TOML file that defines the resistance genes and SNPs. Current species can be
extended by modifying the files, while new species can be added by creating a new TOML file.

Rebuild AMRsearch to generate the databases. If you already have the builder JAR, run it directly from the repository root.

```shell
java -jar build/paarsnp-builder.jar -r resources -l libraries -o build/databases
cp resources/taxid.map build/databases/
```

See the [input format documentation](docs/INPUT_FORMATS.md).

### Contributing to AMRsearch

To propose changes to a public scheme, open an issue or pull request in the [public AMR library repository](https://github.com/pathogenwatch-oss/amr-libraries).

Alternatively, create a GitHub issue with the request or contact the CGPS directly.
