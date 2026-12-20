#include <malloc.h>

#include "my_application.h"

int main(int argc, char** argv) {
#if defined(__GLIBC__)
  // Buffers grandes e temporarios (imagens rasterizadas, fontes) devem ir
  // direto para mmap e voltar ao SO quando liberados, em vez de ficarem
  // retidos nas arenas do glibc depois de fechar o visualizador.
  // Ver docs/doc_render/memory_manager.md.
  mallopt(M_MMAP_THRESHOLD, 128 * 1024);
  mallopt(M_TRIM_THRESHOLD, 128 * 1024);
#endif
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc, argv);
}
