for f in *_out.tar.gz; do
  outdir="${f%_out.tar.gz}"
  [ -d "$outdir" ] || echo "$f"
done | parallel -j 8 'echo "Untarring {}"; tar -xzf {}'
