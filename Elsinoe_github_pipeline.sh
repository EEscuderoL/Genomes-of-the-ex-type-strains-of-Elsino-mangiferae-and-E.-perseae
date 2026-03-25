# The following instructions outline the steps taken to perform genome assembly of the CBS 22650 and CBS 40634 Elsinoe isolates 
# genome using Illumina and Oxford Nanopore Technologies (ONT) sequencing data as well as de novo (hybrid) assembly. The workflow includes 
# quality control, trimming, assembly, polishing and annotation steps for each type of sequencing data.

# Illumina assembly

# QC using FASTQC v.12.1

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="fastqc"
#SBATCH --output=fastqc.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/

/opt/ohpc/pub/containers/BIO/fastqc-0.12.1.sif fastqc -t 64 -o illumina/ illumina/illumina_1.fastq.gz illumina/illumina_2.fastq.gz

# Trimming using Fastp v.0.23.3

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="fastp"
#SBATCH --output=fastp.out.%j


export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/

/opt/ohpc/pub/containers/BIO/fastp-0.23.3.sif fastp --in1 illumina/illumina1.fastq.gz --in2 illumina/illumina2.fastq.gz \
 --out1 illumina/illumina_1.fastq.gz --out2 illumina/illumina_2.fastq.gz \
 --unpaired1 illumina/illumina_u1.fastq.gz --unpaired2 illumina/illumina_u2.fastq.gz -w $SLURM_CPUS_PER_TASK

# Assembly using Abyss v.2.3.10

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="abyss"
#SBATCH --output=abyss.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/illumina/

/opt/ohpc/pub/containers/BIO/abyss-2.3.10.sif abyss-pe np=64 j=64 k=31 B=1G \
 name=cbs22650-illumina in='/home/efrain.escudero/cbs22650/illumina/illumina_1.fastq.gz \
 /home/efrain.escudero/cbs22650/illumina/illumina_2.fastq.gz'

# Polishing using NextPolish v.1.4.1

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="nextpolish"
#SBATCH --output=np.masurca3.out.%j
#SBATCH --mail-user=efrain.escudero@ucr.ac.cr
#SBATCH --mail-type=END,FAIL

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

source $HOME/bin/miniforge3/bin/activate

mamba activate nextpolish

cd /home/efrain.escudero/cbs22650/scripts/

nextPolish nextpolish.cfg

mamba deactivate

# nextPolish configuration file (nextpolish.cfg)

[General]
job_type = local
job_prefix = nextpolish
task = best
rewrite = yes
rerun = 3
parallel_jobs = 8
multithread_jobs = 8
genome = /home/efrain.escudero/cbs22650/illumina/cbs22650-illumina-contigs.fa
genome_size = auto
workdir  = /home/efrain.escudero/cbs22650/illumina/
polish_options = -p 8

[sgs_option]
sgs_fofn = /home/efrain.escudero/cbs22650/illumina/illumina.fofn
sgs_options = -max_depth 100 -min_read_len 35 -min_mapq 20 -min_identity 0.8

# ONT Assembly

# QC and trimming using Porechop v.0.2.4

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="porechop"
#SBATCH --output=porechop.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/

/opt/ohpc/pub/containers/BIO/porechop-0.2.4.sif porechop -i nanopore/cbs22650-ont.fastq.gz \
-o porechop/cbs22650-porechop.fastq.gz --threads $SLURM_CPUS_PER_TASK

# Assembly using Hifiasm v.0.25.0-r726

#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="hifiasm"
#SBATCH --output=hifi.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate hifiasm

cd ./

hifiasm -t $SLURM_CPUS_PER_TASK --primary -o cbs22650.asm --ont ../porechop/cbs22650-porechop.fastq.gz

# de Novo (Hybrid) Assembly

# QC and trimming were performed as described in the previous sections for both Illumina and ONT data.

# Assembly using MaSuRCA v.4.1.1

#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="masurca"
#SBATCH --output=masurca3.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/masurca3

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc
mamba activate masurca

masurca -i /home/efrain.escudero/cbs22650/illumina/illumina_1.fastq.gz,/home/efrain.escudero/cbs22650/illumina/illumina_2.fastq.gz \
 -r /home/efrain.escudero/cbs22650/nanopore/cbs22650-porechop.fastq \
 -t $SLURM_CPUS_PER_TASK -p /home/efrain.escudero/cbs22650/masurca3/

mamba deactivate

# Polishing was done using NextPolish.

# Quality assessment of the assemblies was performed using Quast v.5.2.0, the following example
# was made for the nanopore assembly but the same procedure was followed for the Illumina and hybrid assemblies.

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=21:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=64
####SBATCH --cpus-per-task=64
#SBATCH --job-name="quast"
#SBATCH --output=quastnp.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/

/opt/ohpc/pub/containers/BIO/quast-5.2.0.sif quast nextpolish/genome.nextpolish.fasta \
 -o quast -t $SLURM_NTASKS --nanopore porechop/cbs22650-porechop.fastq.gz \
 -1 illumina/illumina_1.fastq.gz -2 illumina/illumina_2.fastq.gz

# Gene prediction and annotation
# Genome assemblies were converted to FASTA format using Seqkit v.2.10.0

seqkit fq2fa cbs22650-porechop.fastq.gz -o cbs22650-porechop.fasta

# Gene prediction was done using Funannotate v.1.8.17 following the pipeline by Palmer and Stajich, 2020 (see manuscript for full reference)
# with ab initio prediction using Augustus v.3.5.0 

# Funannotate clean step

#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="funannotate"
#SBATCH --output=funannotate.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/porechop/

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate funannotate

funannotate clean -i cbs22650-porechop.fasta \
 --cpus $SLURM_CPUS_PER_TASK \
 -o /home/efrain.escudero/cbs22650/fun-pipeline/cleaned-cbs22650.fasta

# funaannotate sort step

#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="funannotate"
#SBATCH --output=funannotate.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/csb22650/

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate funannotate

funannotate sort -i /home/efrain.escudero/cbs40634/fun-pipeline/cleaned-cbs22650.fasta \
 -o /home/efrain.escudero/cbs40634/fun-pipeline/sorted-cbs22650.fasta --minlen 500

# funannotate mask step

#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="funannotate"
#SBATCH --output=funannotate.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/csb22650/

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate funannotate

funannotate mask -i /home/efrain.escudero/cbs40634/fun-pipeline/sorted-cbs22650.fasta \
 --cpus $SLURM_CPUS_PER_TASK \
 -o /home/efrain.escudero/cbs40634/fun-pipeline/masked-cbs22650.fasta

# Funannotate predict step

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="funannotate"
#SBATCH --output=funannotate.out.%j


export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/csb22650/

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate funannotate

funannotate predict -i /home/efrain.escudero/cbs22650/fun-pipeline/masked-cbs22650.fasta \
 -o /home/efrain.escudero/cbs22650/fun-pipeline/predictions \
 -s "Elisnoe mangifera" --busco_seed_species Sphaceloma_murrayae \
 --augustus_species Sphaceloma_murrayae \
 --cpus $SLURM_CPUS_PER_TASK

# Genome completeness was assessed using BUSCO v.6.0.0

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="busco"
#SBATCH --output=busco-ont.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/

/opt/ohpc/pub/containers/BIO/busco-5.8.0.sif busco -i fun-pipeline/masked-cbs22650.fasta -l dothideomycetes_odb10 -o busco2 -m geno -c $SLURM_CPUS_PER_TASK

# Identification of orthologous groups was done using eggNOG-mapper v2.1.12

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="eggnog"
#SBATCH --output=eggnog.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

cd /home/efrain.escudero/cbs22650/fun-pipeline/

/opt/ohpc/pub/containers/BIO/eggnog-mapper-2.1.12.sif emapper.py \
    --cpu $SLURM_CPUS_PER_TASK \
    --output_dir eggnog/ \
    --data_dir /home/efrain.escudero/eggnogDB \
    -i predict_results/Elsinoe_mangifera.proteins.fa \
    -o mangifera_emapper_out \
    -m diamond \

# Annotation of secondary metabolites using AntiSMASH v.7.1.0

#SBATCH --partition=parallel
#SBATCH --account=parallel-24h
#SBATCH --time=24:00:00
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=64
#SBATCH --job-name="antismash"
#SBATCH --output=anti.out.%j
#SBATCH --mail-user=efrain.escudero@ucr.ac.cr
#SBATCH --mail-type=END,FAIL

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate antismash-7

cd ./

antismash --taxon fungi --output-dir annotations-7-gff/ --genefinding-tool none \
 --genefinding-gff3 predict_results/Elsinoe_mangifera.gff3 -c 64 predict_results/Elsinoe_mangifera.gbk

# Phylogenomic analysis was performed with protein sequences retreived with Augustus from additional 25 additional Elsinoe genomes
# Cercospora beticola (Mycosphaerellaceae,Capnodiales, Dothideomycetes) was used as the outgroup.

#!/bin/bash
#SBATCH --partition=parallel
#SBATCH --time=24:00:00
#SBATCH --cpus-per-task=64
#SBATCH --job-name="orthofinder"
#SBATCH --output=orthofinder.out.%j

export OMP_NUM_THREADS=$SLURM_CPUS_PER_TASK

OMPI_MCA_pml="ucx"
OMPI_MCA_osc="ucx"

source $HOME/bin/miniforge3/bin/activate
mamba init
source ~/.bashrc

mamba activate orthofinder

cd ./

orthofinder -d -S BLAST  -T iqtree \
 -n blast_iqtree -t $SLURM_CPUS_PER_TASK -a $SLURM_CPUS_PER_TASK \
 -f proteins/
