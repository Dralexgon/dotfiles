# Switch rice: rice <name> | next (the files in config/caelestia/rices, see hypr/rices.lua)
function rice
    hyprctl eval "set_rice('$argv[1]')"
end
