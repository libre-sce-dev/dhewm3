# Included by dhewm3's CMakeLists.txt (CMAKE_PROJECT_INCLUDE), which is built
# without changes.

# SDL2main has main(), which calls the SDL_main() of sce_main.cpp, which calls
# dhewm3's own. Packages run as root, which dhewm3 refuses to: it gets another
# user ID from sce_main.cpp
set_source_files_properties(sys/linux/main.cpp PROPERTIES
                            COMPILE_DEFINITIONS "main=dhewm3_main;getuid=dhewm3_getuid")
add_library(sce_main STATIC ${CMAKE_CURRENT_LIST_DIR}/sce_main.cpp)
target_link_libraries(sce_main SDL2::SDL2 SceAppContent)
set(SDL2_LIBRARY SDL2::SDL2main sce_main SDL2::SDL2)

# Look for the game libraries and the game data in /app0/dhewm3
set(CMAKE_INSTALL_LIBDIR /app0)
set(CMAKE_INSTALL_DATADIR /app0)

# The game libraries use the C and C++ libraries of the executable
set(CMAKE_ENABLE_EXPORTS ON)

# Only for downloads from multiplayer servers
set(CMAKE_DISABLE_FIND_PACKAGE_CURL ON)
