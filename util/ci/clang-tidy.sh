#! /bin/bash -eu

cmake -B build -DCMAKE_BUILD_TYPE=Debug \
	-DCMAKE_EXPORT_COMPILE_COMMANDS=ON \
	-DRUN_IN_PLACE=TRUE \
	-DENABLE_GETTEXT=FALSE \
	-DBUILD_SERVER=TRUE
cmake --build build --target GenerateVersion GenerateBuiltinFilesCpp

# El fork WASM contiene unidades que solo se compilan con Emscripten.
# clang-tidy de CI usa el compilador nativo y no tiene esos headers,
# asi que las excluimos del chequeo nativo; el resto de src sigue revisandose.
./util/ci/run-clang-tidy.py \
	-clang-tidy-binary=$CLANG_TIDY -p build \
	-quiet -config="$(cat .clang-tidy)" \
	'^(?!.*\/irr\/src\/)(?:.*\/)?src\/(?!mainloop\.cpp$|network\/address\.cpp$).*'
