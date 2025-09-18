#!/usr/bin/env nextflow

nextflow.enable.dsl=2

// Define input parameters with defaults
params.reads = "${baseDir}/reads/*.fastq.gz"
params.db_pattern = "${baseDir}/kma_*mer"
params.outdir = "${baseDir}/output"
params.threads = 8

// Log parameters
log.info """
=======================================================
KMA MULTI-DATABASE WORKFLOW
=======================================================
Reads        : ${params.reads}
DB Pattern   : ${params.db_pattern}
Output Dir   : ${params.outdir}
Threads      : ${params.threads}
=======================================================
"""

// Define input channels
read_files = Channel.fromPath(params.reads, checkIfExists: true)
    .map { file -> tuple(file.simpleName, file) }

// Get the database files, excluding .name extension to get the base path
db_files = Channel.fromPath("${params.db_pattern}.name", checkIfExists: true)
    .map { file -> 
        def dbName = file.name.replace('.name', '')
        def dbPath = file.parent.toString() + '/' + dbName
        def dbShortName = dbName.split('_')[1] // Extract the '19mer', '21mer' part
        tuple(dbShortName, dbPath)
    }

// Print all detected read files and databases
read_files.view { readName, readFile -> "FASTQ: $readFile" }
db_files.view { dbName, dbPath -> "DB: $dbPath" }

// Combine reads with databases to create all combinations
combinations = read_files.combine(db_files)

process RUN_KMA {
    tag "${readName}_${dbName}"
    publishDir params.outdir, mode: 'copy'

    input:
    tuple val(readName), path(readFile), val(dbName), val(dbPath)

    output:
    path "${readName}_${dbName}kmaout*", emit: kma_results
    
    script:
    """
    # Run KMA alignment
    kma -i ${readFile} -o ${readName}_${dbName}kmaout -t_db ${dbPath} -t ${params.threads} -mem_mode -and -apm f

    # Make sure the command ran
    echo "KMA run completed for ${readName} against database ${dbName}"
    """
}

// Define workflow
workflow {
    // Run KMA for all read-db combinations
    RUN_KMA(combinations)
    
    // Optional: Collect and combine results
    RUN_KMA.out.kma_results.collect()
        .subscribe { 
            println "All KMA results generated: ${it.size()} files"
        }
}
