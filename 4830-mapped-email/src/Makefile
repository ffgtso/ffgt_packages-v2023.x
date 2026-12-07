all: mapped_email

CFLAGS += -Wall -g -fPIC -D_GNU_SOURCE

mapped_email: mapped_email.c
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) -o $@ $< $(LDLIBS)
