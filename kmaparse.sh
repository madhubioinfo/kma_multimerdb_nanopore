# Combine all .res files into one table with filename included
(
  echo -e "File\tTemplate\tScore\tExpected\tTemplate_length\tTemplate_Identity\tTemplate_Coverage\tQuery_Identity\tQuery_Coverage\tDepth\tq_value\tp_value"
  for f in *.res; do
    awk -v fname="$f" '
      BEGIN {OFS="\t"}
      $1 !~ /^#/ && NF > 1 {
        print fname, $0
      }
    ' "$f"
  done
) > combined_res.tsv

