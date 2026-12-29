/* dhewm3 PS4 & PS5 port: starts the game on the console.
 *
 * This file is part of the dhewm3 PS4 & PS5 port, and under the same license as
 * dhewm3: the GNU General Public License, version 3 or (at your option) any
 * later version.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>

#include <SDL_main.h>

#define MAX_ARGS 64


/* Doom 3 puts big buffers on the stack, and is used to 8 MiB of it, as on Linux */
unsigned int sceUserMainThreadStackSize = 8 * 1024 * 1024;


/* The main() of dhewm3, see sce.cmake */
int dhewm3_main(int argc, char **argv);


extern "C" uid_t
dhewm3_getuid(void) {
  return 1;
}


#define SCE_SYSMODULE_APP_CONTENT 0x00b4

typedef struct {
  char data[17];
  char padding[3];
} entitlement_label_t;

typedef struct {
  entitlement_label_t label;
  unsigned int status;
} addcont_info_t;

typedef struct {
  char data[16];
} mount_point_t;

extern "C" {
int sceSysmoduleLoadModule(unsigned short id);
int sceAppContentInitialize(const void *init, void *boot);
int sceAppContentGetAddcontInfoList(unsigned int service, addcont_info_t *list,
                                    unsigned int size, unsigned int *count);
int sceAppContentAddcontMount(unsigned int service,
                              const entitlement_label_t *label,
                              mount_point_t *mount_point);
}


/**
 * Mount the add-on content (the full game, and Resurrection of Evil), and have
 * dhewm3 look for game data in it. dhewm3 has two search paths to spare.
 **/
static int
add_addcont(int argc, const char **argv) {
  static const char *cvars[] = {"fs_cdpath", "fs_devpath"};
  static mount_point_t dirs[2];
  addcont_info_t list[64];
  unsigned char init[32] = {0};
  unsigned char boot[40] = {0};
  unsigned int count = 0;
  int mounted = 0;
  int err;

#ifdef __ORBIS__
  sceSysmoduleLoadModule(SCE_SYSMODULE_APP_CONTENT);
#endif
  sceAppContentInitialize(init, boot);

  if((err=sceAppContentGetAddcontInfoList(0, list, 64, &count)) < 0) {
    printf("Couldn't list the add-on content: 0x%08x\n", err);
    return argc;
  }

  /* The list may have content that is not installed, which does not mount */
  for(unsigned int i=0; i<count && i<64 && mounted<2; i++) {
    if((err=sceAppContentAddcontMount(0, &list[i].label,
                                      &dirs[mounted])) < 0) {
      printf("Couldn't mount add-on content %.17s: 0x%08x\n",
             list[i].label.data, err);
      continue;
    }
    argv[argc++] = "+set";
    argv[argc++] = cvars[mounted];
    argv[argc++] = dirs[mounted].data;
    mounted++;
  }

  return argc;
}


int
SDL_main(int argc, char **argv) {
  const char *args[MAX_ARGS + 7] = {0};

  /* The other threads of the game need a big stack too */
  setenv("SDL_THREAD_STACK_SIZE", "4194304", 0);

  /* Four times the pixels is too slow on a 4K screen, the console upscales */
  setenv("VIDEOOUT_RESOLUTION", "1080", 0);

  if(argc > MAX_ARGS) {
    argc = MAX_ARGS;
  }
  memcpy(args, argv, argc * sizeof(char *));

  argc = add_addcont(argc, args);

  return dhewm3_main(argc, (char **)args);
}
