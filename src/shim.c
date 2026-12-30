/* SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The C side of Lamplight. GLib calls a callback with C arguments, and GnuCOBOL cannot
 * declare such a function. Each callback here passes its call on to lp_event in COBOL as
 * the number of the event and up to two pointers. The three functions at the end connect
 * a callback, because GnuCOBOL calls C without a prototype and cannot pass an int where
 * C expects a pointer.
 *
 * The file holds no decisions: tests/shim-has-no-logic.sh fails on any branch or loop.
 */

#include <glib.h>
#include <glib-object.h>
#include <glib-unix.h>
#include <libcob.h>

int lp_event (int *tag, void **first, void **second);

static int
deliver (gpointer data, void *first, void *second)
{
  int tag = GPOINTER_TO_INT (data);

  /* A COBOL program takes the number of its arguments from the last COBOL CALL, and
     treats any argument past that number as missing. C has to state the number. */
  cob_get_global_ptr ()->cob_call_params = 3;
  return lp_event (&tag, &first, &second);
}

static void
on_one (void *first, gpointer data)
{
  deliver (data, first, NULL);
}

static void
on_two (void *first, void *second, gpointer data)
{
  deliver (data, first, second);
}

static void
on_three (void *first, void *second, G_GNUC_UNUSED void *third, gpointer data)
{
  deliver (data, first, second);
}

static gboolean
on_one_answer (void *first, gpointer data)
{
  return deliver (data, first, NULL) != 0;
}

static int
on_two_answer (void *first, void *second, gpointer data)
{
  return deliver (data, first, second);
}

static gboolean
on_time (gpointer data)
{
  return deliver (data, NULL, NULL) != 0;
}

static gboolean
on_fd (int fd, G_GNUC_UNUSED GIOCondition condition, gpointer data)
{
  return deliver (data, GINT_TO_POINTER (fd), NULL) != 0;
}

/* The order follows the shape numbers in tags.cpy. */
static const GCallback shapes[] = {
  G_CALLBACK (on_one),
  G_CALLBACK (on_two),
  G_CALLBACK (on_three),
  G_CALLBACK (on_one_answer),
  G_CALLBACK (on_two_answer),
};

void
lp_connect (gpointer instance, const char *signal, int shape, int tag)
{
  g_signal_connect_data (instance, signal, shapes[shape], GINT_TO_POINTER (tag), NULL, 0);
}

int
lp_every_second (int tag)
{
  return g_timeout_add_seconds (1, on_time, GINT_TO_POINTER (tag));
}

int
lp_watch_fd (int fd, int tag)
{
  return g_unix_fd_add (fd, G_IO_IN, on_fd, GINT_TO_POINTER (tag));
}
