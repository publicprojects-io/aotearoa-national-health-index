cmake_minimum_required(VERSION 3.16)

project(aotearoa_national_health_index
  VERSION 0.1.0
  DESCRIPTION "Validate the National Health Index (NHI) Number of New Zealand"
  HOMEPAGE_URL "https://github.com/publicprojects-io/aotearoa-national-health-index/tree/main/implementations/cpp"
  LANGUAGES CXX)

include(GNUInstallDirs)

# The header-only library: link publicprojects::aotearoa_national_health_index to get the include path and C++17.
add_library(aotearoa_national_health_index INTERFACE)
add_library(publicprojects::aotearoa_national_health_index ALIAS aotearoa_national_health_index)
target_include_directories(aotearoa_national_health_index INTERFACE
  $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
  $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>)
target_compile_features(aotearoa_national_health_index INTERFACE cxx_std_17)

# cmake --install puts the header and a package configuration in place, so that
# find_package(aotearoa_national_health_index CONFIG REQUIRED) provides publicprojects::aotearoa_national_health_index.
install(TARGETS aotearoa_national_health_index EXPORT aotearoa_national_health_index-targets)
install(DIRECTORY include/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT aotearoa_national_health_index-targets
  FILE aotearoa_national_health_indexConfig.cmake
  NAMESPACE publicprojects::
  DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/aotearoa_national_health_index)

# The tests build only when this is the top-level project, not when it is fetched by another.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  option(BUILD_TESTING "Build the tests" ON)
  if(BUILD_TESTING)
    enable_testing()
    add_executable(test_aotearoa_national_health_index tests/test_aotearoa_national_health_index.cpp tests/second_unit.cpp)
    target_link_libraries(test_aotearoa_national_health_index PRIVATE publicprojects::aotearoa_national_health_index)
    set_target_properties(test_aotearoa_national_health_index PROPERTIES CXX_EXTENSIONS OFF)
    if(MSVC)
      target_compile_options(test_aotearoa_national_health_index PRIVATE /W4 /WX /utf-8)
    else()
      target_compile_options(test_aotearoa_national_health_index PRIVATE -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion -Wshadow)
    endif()
    add_test(NAME test_aotearoa_national_health_index COMMAND test_aotearoa_national_health_index)
  endif()
endif()
