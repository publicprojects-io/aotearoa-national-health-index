# An alternative to the Makefile:
#   cmake -S . -B build/cmake && cmake --build build/cmake && ctest --test-dir build/cmake
cmake_minimum_required(VERSION 3.16)
project(aotearoa_national_health_index LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS OFF)

add_library(aotearoa_national_health_index STATIC src/aotearoa_national_health_index.c)
target_include_directories(aotearoa_national_health_index PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
if(NOT MSVC)
  target_compile_options(aotearoa_national_health_index PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
endif()

include(CTest)
if(BUILD_TESTING)
  add_executable(test_aotearoa_national_health_index tests/test_aotearoa_national_health_index.c)
  target_link_libraries(test_aotearoa_national_health_index PRIVATE aotearoa_national_health_index)
  if(NOT MSVC)
    target_compile_options(test_aotearoa_national_health_index PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion)
  endif()
  add_test(NAME test_aotearoa_national_health_index COMMAND test_aotearoa_national_health_index)
endif()
