/* The runtime's sp_net.c does not compile on a bare newlib (no sendmsg/recvmsg),
   so it is left out. sp_io.c still refers to these four; nothing here uses sockets. */
void *sp_net_pack_sockaddr_in(void) { return 0; }
void *sp_net_pack_sockaddr_un(void) { return 0; }
int sp_net_take_resolution_error(void) { return 0; }
void *sp_net_unix_path(void) { return 0; }
