# ConfigureForBuildType.cmake: apply compile and link options per build type and
# compiler frontend.
#
# Frontends: MSVC-style (cl.exe and clang-cl, both set MSVC), GNU-style (GCC,
# Clang, AppleClang) and Emscripten.
#
# Usage: include(cmake/ConfigureForBuildType.cmake)
# configure_for_build_type(target_name)

cmake_minimum_required(VERSION 3.10 FATAL_ERROR)

# /Qspectre needs the Spectre-mitigated VC runtime libraries, which most CI
# images do not install. ON for local and shipped Release builds; CI sets OFF.
# clang-cl does not implement /Qspectre.
option(SATURN_HARDENING_SPECTRE
       "Enable /Qspectre on MSVC Release (needs Spectre-mitigated VC libs)" ON)

# ASan and TSan cannot share one build, so the Sanitizers config builds one of:
# address (ASan + UBSan, default) or thread (TSan).
set(SATURN_SANITIZER
    "address"
    CACHE
      STRING
      "Sanitizer for the Sanitizers config: 'address' (ASan+UBSan) or 'thread' (TSan)"
)
set_property(CACHE SATURN_SANITIZER PROPERTY STRINGS address thread)

function(configure_for_build_type target)
  get_target_property(_saturn_target_type ${target} TYPE)

  # clang-cl reports ID Clang but sets MSVC; treat it as an MSVC-style frontend.
  set(_is_msvc_frontend FALSE)
  set(_is_clang_cl FALSE)
  set(_is_gnu_frontend FALSE)
  if(MSVC)
    set(_is_msvc_frontend TRUE)
    if(CMAKE_CXX_COMPILER_ID MATCHES "Clang")
      set(_is_clang_cl TRUE)
    endif()
  elseif(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang|AppleClang")
    set(_is_gnu_frontend TRUE)
  endif()

  # Common warning flags to be applied to all build types
  if(_is_gnu_frontend)
    target_compile_options(
      ${target}
      PRIVATE -Wall
              -Wextra
              -Wpedantic
              -Wformat=2
              -Wformat-security
              -Wnon-virtual-dtor
              -Woverloaded-virtual
              -Wshadow
              -Wunused)
  elseif(_is_msvc_frontend)
    target_compile_options(
      ${target}
      PRIVATE /W4
              /permissive-
              /w14640 # Enable strict type checking
              /w14265 # Class has virtual functions but destructor is not
                      # virtual
              /w14826 # Conversion from 'type1' to 'type2' is sign-extended
              /w14928 # Illegal copy-initialization
    )
    if(_is_clang_cl)
      # Ninja does not set the exception model the way the VS generator does.
      target_compile_options(${target} PRIVATE /EHsc)
    else()
      # C++20-conformant preprocessor; clang-cl already conforms.
      target_compile_options(${target} PRIVATE /Zc:preprocessor)
    endif()
    # /sdl (Release) turns C4996 deprecations of portable CRT calls (getenv,
    # gmtime...) into errors; the code keeps the portable forms.
    target_compile_definitions(${target} PRIVATE _CRT_SECURE_NO_WARNINGS
                                                 _CRT_NONSTDC_NO_WARNINGS)
  elseif(EMSCRIPTEN)
    target_compile_options(
      ${target}
      PRIVATE -Wall
              -Wextra
              -Wpedantic
              -Wformat=2
              -Wformat-security
              -Wnon-virtual-dtor
              -Woverloaded-virtual
              -Wshadow
              -Wunused)
  endif()

  # Debug configuration
  if(_is_gnu_frontend)

    target_compile_options(${target} PRIVATE $<$<CONFIG:Debug>:-O0 -g>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Debug>:SATURN_DEBUG_BUILD>)

  elseif(_is_msvc_frontend)

    target_compile_options(${target} PRIVATE $<$<CONFIG:Debug>:/Od /Z7 /RTC1>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Debug>:SATURN_DEBUG_BUILD>)

  elseif(EMSCRIPTEN)

    target_compile_options(${target} PRIVATE $<$<CONFIG:Debug>:-O0 -g>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Debug>:SATURN_DEBUG_BUILD>)
    target_link_options(${target} PRIVATE $<$<CONFIG:Debug>:-sASSERTIONS=2
                        -sSTACK_OVERFLOW_CHECK=2 -sSAFE_HEAP=1>)

  endif()

  # Dev configuration
  if(_is_gnu_frontend)

    target_compile_options(
      ${target} PRIVATE $<$<CONFIG:Dev>:-O2 -g -fstack-protector
                        -fno-omit-frame-pointer>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Dev>:SATURN_DEV_BUILD>)
    target_link_options(${target} PRIVATE $<$<CONFIG:Dev>:-flto>)

  elseif(_is_msvc_frontend)

    target_compile_options(${target} PRIVATE $<$<CONFIG:Dev>:/GS /O2 /Ob1 /Zi>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Dev>:SATURN_DEV_BUILD>)
    if(NOT _is_clang_cl)
      # link.exe is invoked directly, so clang-cl LTO flags would be ignored.
      target_link_options(${target} PRIVATE $<$<CONFIG:Dev>:/LTCG>)
    endif()

  elseif(EMSCRIPTEN)

    target_compile_options(
      ${target} PRIVATE $<$<CONFIG:Dev>:-O2 -g -fstack-protector
                        -fno-omit-frame-pointer>)
    target_compile_definitions(${target}
                               PRIVATE $<$<CONFIG:Dev>:SATURN_DEV_BUILD>)
    target_link_options(${target} PRIVATE $<$<CONFIG:Dev>:-flto -sASSERTIONS=1>)

  endif()

  # Release configuration
  if(_is_gnu_frontend)

    target_compile_options(
      ${target}
      PRIVATE $<$<CONFIG:Release>:-O3
              -Wconversion
              -Wsign-conversion
              -Wcast-qual
              -Wdouble-promotion
              -Wold-style-cast
              -Wdeprecated
              -Wundef
              -fstack-protector-strong
              -fno-common
              -D_FORTIFY_SOURCE=2
              -fvisibility=hidden
              -fvisibility-inlines-hidden>)
    # Objects linked into a shared library must be -fPIC: -fPIE relocations
    # (e.g. TLS R_X86_64_TPOFF32) are rejected when making a .so. Only
    # executables keep -fPIE for ASLR. Coming after CMake's own -fPIC, a blanket
    # -fPIE used to win and broke the linux-release link.
    if(_saturn_target_type STREQUAL "EXECUTABLE")
      target_compile_options(${target} PRIVATE $<$<CONFIG:Release>:-fPIE>)
    else()
      target_compile_options(${target} PRIVATE $<$<CONFIG:Release>:-fPIC>)
    endif()
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Release>:SATURN_RELEASE_BUILD>)
    target_link_options(${target} PRIVATE $<$<CONFIG:Release>:-flto>)

  elseif(_is_msvc_frontend)

    target_compile_options(
      ${target}
      PRIVATE $<$<CONFIG:Release>:/GS
              /guard:cf
              /sdl
              /analyze
              /O2
              /Ob3
              /GL
              /Gy
              /we4289
              /w14905
              /w14906>)
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Release>:SATURN_RELEASE_BUILD
                        _FORTIFY_SOURCE=2>)
    if(SATURN_HARDENING_SPECTRE AND NOT _is_clang_cl)
      target_compile_options(${target} PRIVATE $<$<CONFIG:Release>:/Qspectre>)
    endif()
    if(NOT _is_clang_cl)
      target_link_options(${target} PRIVATE $<$<CONFIG:Release>:/LTCG>)
    endif()

  elseif(EMSCRIPTEN)

    target_compile_options(
      ${target}
      PRIVATE $<$<CONFIG:Release>:-O3
              -Wconversion
              -Wsign-conversion
              -Wcast-qual
              -Wdouble-promotion
              -Wold-style-cast
              -Wdeprecated
              -Wundef
              -fstack-protector-strong
              -fno-common
              -fvisibility=hidden>)
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Release>:SATURN_RELEASE_BUILD>)
    target_link_options(${target} PRIVATE $<$<CONFIG:Release>:-flto>)

  endif()

  # Sanitizers configuration: SATURN_SANITIZER picks ASan+UBSan or TSan.
  if(_is_gnu_frontend)

    if(SATURN_SANITIZER STREQUAL "thread")
      set(_saturn_san_flags -fsanitize=thread)
    else()
      set(_saturn_san_flags -fsanitize=address -fsanitize=undefined)
    endif()
    target_compile_options(
      ${target}
      PRIVATE $<$<CONFIG:Sanitizers>:-g
              -O0
              -fno-omit-frame-pointer
              -fno-optimize-sibling-calls
              -fno-inline
              -fno-common
              ${_saturn_san_flags}>)
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Sanitizers>:SATURN_SANITIZERS>)
    target_link_options(${target} PRIVATE
                        $<$<CONFIG:Sanitizers>:${_saturn_san_flags}>)

  elseif(_is_msvc_frontend)

    target_compile_options(
      ${target} PRIVATE $<$<CONFIG:Sanitizers>:/Zi /Od /RTC1 /DEBUG:FULL /MDd
                        /fsanitize=address>)
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Sanitizers>:SATURN_SANITIZERS>)
    target_link_options(${target} PRIVATE
                        $<$<CONFIG:Sanitizers>:/INCREMENTAL:NO /DEBUG:FULL>)

  elseif(EMSCRIPTEN)

    target_compile_options(
      ${target}
      PRIVATE $<$<CONFIG:Sanitizers>:-g
              -O0
              -fno-omit-frame-pointer
              -fno-optimize-sibling-calls
              -fno-inline
              -fno-common
              -fsanitize=address
              -fsanitize=undefined>)
    target_compile_definitions(
      ${target} PRIVATE $<$<CONFIG:Sanitizers>:SATURN_SANITIZERS>)
    target_link_options(
      ${target}
      PRIVATE
      $<$<CONFIG:Sanitizers>:-fsanitize=address
      -fsanitize=undefined
      -sASSERTIONS=2
      -sSTACK_OVERFLOW_CHECK=2
      -sSAFE_HEAP=1>)

  endif()
endfunction()
