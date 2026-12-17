# Rebuilds every table, figure and data/results.js from the raw files.
for (script in sort(list.files("analysis", "\\.R$", full.names = TRUE))) {
  message("Running ", script)
  source(script, local = new.env())
}
