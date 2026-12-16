#!/bin/bash
set -euo pipefail
shopt -s failglob inherit_errexit

BASH_COLOR_BOLD=$'\033''[1m'
BASH_COLOR_NORMAL=$'\033''[0m'
BASH_COLOR_RED=$'\033''[31m'
BASH_COLOR_BLUE=$'\033''[34m'

print_var()
{
    local name="$1"
    declare -n contents="$name"
    if [[ "$(declare -p "$name")" =~ "declare -a" ]]; then
        echo "  $name=(" "${contents[@]@Q}" ")"
    else
        echo "  $name=${contents@Q}"
    fi
}

CACHE=1
GRAPHVIZ=0
MOLD=1
LTO=0
CLANG=1
CFLAGS="${CFLAGS:-}"
CXXFLAGS="${CXXFLAGS:-}"
LDFLAGS="${LDFLAGS:-}"
CMAKE_FLAGS=( '-DCMAKE_EXPORT_COMPILE_COMMANDS=ON' )
BUILD_TYPE="Debug"
CMAKE="cmake"

if ! [[ "$(basename "$(pwd)")" =~ ^build ]]; then
    echo -n "${BASH_COLOR_BLUE}${BASH_COLOR_BOLD}You are building in a directory called '$(pwd)', which doesn't look like a build directory. Is that okay? [y/n] ${BASH_COLOR_NORMAL}"
    if ! read -r -t 10; then
        echo
        echo 'No reply. Aborting just to be safe.'
        exit 1
    fi
    if [[ "$REPLY" != "y" ]]; then
        echo 'Aborting.'
        exit 1
    fi
fi

SCRIPT_ARGS=("$@")

while true; do
    arg="${SCRIPT_ARGS[0]}"
    SCRIPT_ARGS=("${SCRIPT_ARGS[@]:1}")

    case "$arg" in
        gcc)
            echo "Enabling GCC."
            CLANG=0
            ;;
        no-cache)
            echo "Disabling ccache."
            CACHE=0
            ;;
        no-mold)
            echo "Disabling mold."
            MOLD=0
            ;;
        lto)
            echo "Enabling lto."
            LTO=1
            ;;
        asan)
            echo "Enabling ASAN/UBSAN."
            CFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=address,undefined ${CFLAGS}"
            CXXFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=address,undefined ${CXXFLAGS}"
            LDFLAGS="-fsanitize=address,undefined ${LDFLAGS}"
            CMAKE_FLAGS=( -DCMAKE_POSITION_INDEPENDENT_CODE=ON "${CMAKE_FLAGS[@]}" )
            ;;
        msan)
            echo "Enabling MSAN."
            CFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=memory -fsanitize-recover=memory -fsanitize-memory-track-origins=2 ${CFLAGS}"
            CXXFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=memory -fsanitize-recover=memory -fsanitize-memory-track-origins=2 -stdlib=libc++ ${CXXFLAGS}"
            LDFLAGS="-fsanitize=memory -fsanitize-recover=memory -stdlib=libc++ ${LDFLAGS}"
            CMAKE_FLAGS=( -DCMAKE_POSITION_INDEPENDENT_CODE=ON "${CMAKE_FLAGS[@]}" )
            ;;
        tsan)
            echo "Enabling TSAN."
            CFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=thread ${CFLAGS}"
            CXXFLAGS="-O0 -fno-optimize-sibling-calls -fno-omit-frame-pointer -fsanitize=thread ${CXXFLAGS}"
            LDFLAGS="-fsanitize=thread ${LDFLAGS}"
            CMAKE_FLAGS=( -DCMAKE_POSITION_INDEPENDENT_CODE=ON "${CMAKE_FLAGS[@]}" )
            ;;
        assertions)
            CFLAGS="-D_FORTIFY_SOURCE=3 $CFLAGS"
            CXXFLAGS="-D_GLIBCXX_ASSERTIONS=1 -D_FORTIFY_SOURCE=3 $CXXFLAGS"
            ;;
        time)
            echo "Enabling time trace."
            CFLAGS="-ftime-trace ${CXXFLAGS}"
            CXXFLAGS="-ftime-trace ${CXXFLAGS}"
            ;;
        cov)
            echo "Enabling code coverage."
            CFLAGS="-fprofile-instr-generate -fcoverage-mapping ${CFLAGS}"
            CXXFLAGS="-fprofile-instr-generate -fcoverage-mapping ${CXXFLAGS}"
            ;;
        optimize)
            echo "Enabling optimizations."
            CFLAGS="-O3 ${CFLAGS}"
            CXXFLAGS="-O3 ${CXXFLAGS}"
            ;;
        release)
            echo "Enabling Release mode."
            BUILD_TYPE="Release"
            ;;
        release-di)
            echo "Enabling RelWithDebInfo mode."
            BUILD_TYPE="RelWithDebInfo"
            ;;
        minsizerel)
            echo "Enabling MinSizeRel mode."
            BUILD_TYPE="MinSizeRel"
            ;;
        weverything)
            WEVERYTHING_FLAGS=(
                -Weverything
                -Wno-c++98-compat
                -Wno-c++98-compat-pedantic
                -Wno-covered-switch-default
                -Wno-ctad-maybe-unsupported
                -Wno-disabled-macro-expansion
                -Wno-exit-time-destructors
                -Wno-float-equal
                -Wno-global-constructors
                -Wno-missing-noreturn
                -Wno-missing-prototypes
                -Wno-nrvo
                -Wno-padded
                -Wno-pre-c++20-compat-pedantic
                -Wno-range-loop-bind-reference
                -Wno-shadow-field-in-constructor
                -Wno-switch-default
                -Wno-switch-enum
                -Wno-unique-object-duplication
                -Wno-unsafe-buffer-usage
                -Wno-deprecated-copy-with-user-provided-dtor
                -Wno-unused-exception-parameter
                -Wno-unused-macros
                -Wno-unused-member-function
                -Wno-unused-template
                -Wno-weak-vtables
                -Wno-c++20-compat
                -fsafe-buffer-usage-suggestions
            )
            CXXFLAGS="${WEVERYTHING_FLAGS[*]} ${CXXFLAGS}"
            ;;
        werror)
            echo "Enabling Werror."
            CFLAGS="-Werror ${CFLAGS}"
            CXXFLAGS="-Werror ${CXXFLAGS}"
            ;;
        gcc-analyzer)
            echo "Enabling GCC static analyzer."
            SCRIPT_ARGS=(gcc "${SCRIPT_ARGS[@]}")
            CFLAGS="-fanalyzer ${CFLAGS}"
            CXXFLAGS="-fanalyzer ${CXXFLAGS}"
            ;;
        iwyu)
            echo "Enabling IWYU."
            CMAKE_FLAGS+=(-DCMAKE_CXX_INCLUDE_WHAT_YOU_USE=include-what-you-use)
            ;;
        graph)
            echo "Enabling graphviz."
            CMAKE_FLAGS=( "--graphviz=deps.dot" "${CMAKE_FLAGS[@]}" )
            GRAPHVIZ=1
            ;;
        android)
            QT_VERSION=6.12.0
            echo "Enabling android."
            CMAKE="$HOME/qt/$QT_VERSION/android_arm64_v8a/bin/qt-cmake"
            CMAKE_FLAGS=(
                "-DQT_HOST_PATH=/home/vk/qt/$QT_VERSION/gcc_64"
                -DANDROID_SDK_ROOT=/opt/android-sdk
                -DANDROID_NDK_ROOT=/opt/android-sdk/ndk/27.2.12479018
                -DCMAKE_POLICY_VERSION_MINIMUM=3.5
                "${CMAKE_FLAGS[@]}"
            )
            SCRIPT_ARGS=(no-mold no-lto gcc "${SCRIPT_ARGS[@]}")
            ;;
        static)
            CMAKE=static-compat-cmake
            # Dependencies
            # static-compat-cmake
            # static-compat-pkgconf
            # static-compat-qt6-base
            # static-compat-qt6-networkauth
            # static-compat-qt6-svg
            # static-compat-qt6-tools
            # static-compat-qt6-websockets
            # Optional:
            # static-compat-qt6-serialport
            CMAKE_FLAGS=(
                -DCMAKE_DISABLE_FIND_PACKAGE_harfbuzz=ON
                -DGLIB2_DEPENDENCIES='-lgobject-2.0;-lgmodule-2.0;-lglib-2.0;-lmount;-lblkid;-lffi'
                -DBUILD_TESTING=OFF
            )
            SCRIPT_ARGS=(no-mold gcc "${SCRIPT_ARGS[@]}")
            ;;
        mingw-static)
            QT_VERSION=6.10.1
            echo "Enabling static MingW."
            PREFIX="/usr/x86_64-w64-mingw32/lib"
            LIBRARIES_THAT_BREAK_THE_STATIC_BUILD=(
                "$PREFIX/libfreetype.dll.a"
                "$PREFIX/libharfbuzz.dll.a"
                "$PREFIX/libjpeg.dll.a"
                "$PREFIX/libpcre2-16.dll.a"
                "$PREFIX/libpng.dll.a"
                "$PREFIX/libz.dll.a"
            )
            FOUND_BREAKING_LIBRARIES=()
            for BREAKING_LIBRARY in "${LIBRARIES_THAT_BREAK_THE_STATIC_BUILD[@]}"; do
                if [[ -f "$BREAKING_LIBRARY" ]]; then
                    FOUND_BREAKING_LIBRARIES+=("$BREAKING_LIBRARY")
                fi
            done
            if (("${#FOUND_BREAKING_LIBRARIES[@]}")); then
                echo Found import libraries that break the static-ness of the build. Remove them by:
                echo "sudo rm" "${FOUND_BREAKING_LIBRARIES[@]}"
                exit 1
            fi
            CMAKE=x86_64-w64-mingw32-cmake-static
            SCRIPT_ARGS=(no-mold gcc "${SCRIPT_ARGS[@]}")
            ;;
        mingw)
            QT_VERSION=6.10.1
            echo "Enabling MingW."
            CMAKE=x86_64-w64-mingw32-cmake
            CMAKE_FLAGS=(-DQT_HOST_PATH="$HOME/qt/$QT_VERSION/gcc_64" -DCMAKE_FIND_ROOT_PATH="$HOME/qt/$QT_VERSION/mingw_64")
            SCRIPT_ARGS=(no-mold no-lto gcc "${SCRIPT_ARGS[@]}")
            ;;
        wasm)
            QT_VERSION=6.10.1
            echo "Enabling wasm."
            CMAKE="$HOME/qt/$QT_VERSION/wasm_singlethread/bin/qt-cmake"
            CMAKE_FLAGS=( "-DQT_HOST_PATH=/home/vk/qt/$QT_VERSION/gcc_64" -DBUILD_SHARED_LIBS=OFF "${CMAKE_FLAGS[@]}" )
            ;;
        cmake=*)
            echo -n "Setting CMAKE to "
            CMAKE="${arg#cmake=}"
            echo "${CMAKE@Q}"
            ;;
        install=*)
            INSTALL_PREFIX="${arg#install=}"
            echo "Setting CMAKE_INSTALL_PREFIX to ${INSTALL_PREFIX@Q}"
            CMAKE_FLAGS=( -DCMAKE_INSTALL_PREFIX="$INSTALL_PREFIX" "${CMAKE_FLAGS[@]}" )
            ;;
        *)
            SCRIPT_ARGS+=("$arg")
            break
            ;;
    esac
done

EXTRA_ARGS=( "${SCRIPT_ARGS[@]}" )

if [[ "${#EXTRA_ARGS[@]}" = 0 ]]; then
    echo "${BASH_COLOR_RED}${BASH_COLOR_BOLD}Warning: no arguments supplied. CMake needs at least the source directory.${BASH_COLOR_NORMAL}"
    echo "${BASH_COLOR_RED}${BASH_COLOR_BOLD}CMake will probably error out.${BASH_COLOR_NORMAL}"
fi

if [[ "$CLANG" = 1 ]]; then
    CC="clang"
    CXX="clang++"
    LD="clang"
    CFLAGS="-Xclang -fno-pch-timestamp ${CFLAGS}"
    CXXFLAGS="-Xclang -fno-pch-timestamp ${CXXFLAGS}"
else
    CC="${CC:-}"
    CXX="${CXX:-}"
    LD="${LD:-}"
fi

if [[ "$CACHE" = 1 ]]; then
    CMAKE_FLAGS=( '-DCMAKE_C_COMPILER_LAUNCHER=ccache' '-DCMAKE_CXX_COMPILER_LAUNCHER=ccache' "${CMAKE_FLAGS[@]}" )
fi

if [[ "$MOLD" = 1 ]]; then
    LDFLAGS="-fuse-ld=mold ${LDFLAGS:-}"
fi

if [[ "$LTO" = 1 ]]; then
    CMAKE_FLAGS=('-DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON' "${CMAKE_FLAGS[@]}")
fi

CMAKE_FLAGS=( "-DCMAKE_BUILD_TYPE=$BUILD_TYPE" "${CMAKE_FLAGS[@]}" )

if [[ "${CXX}" = clang++ ]]; then
    CXXFLAGS="-ferror-limit=0 ${CXXFLAGS}"
fi

print_var CACHE
print_var GRAPHVIZ
print_var MOLD
print_var LTO
print_var CC
print_var CXX
print_var LD
print_var CFLAGS
print_var CXXFLAGS
print_var LDFLAGS
print_var CMAKE_FLAGS
print_var BUILD_TYPE
print_var CMAKE
print_var EXTRA_ARGS

COMMAND=(
    env
    CC="${CC}"
    CXX="${CXX}"
    LD="${LD}"
    CFLAGS="${CFLAGS}"
    CXXFLAGS="${CXXFLAGS}"
    LDFLAGS="${LDFLAGS}"
    "$CMAKE"
    "${CMAKE_FLAGS[@]}"
    "${EXTRA_ARGS[@]}"
)
echo "${COMMAND[@]@Q}"
"${COMMAND[@]}"

if [[ "$GRAPHVIZ" = 1 ]]; then
    dot -Tpng deps.dot -o deps.png
    echo Dependency graph saved as deps.png.
fi
