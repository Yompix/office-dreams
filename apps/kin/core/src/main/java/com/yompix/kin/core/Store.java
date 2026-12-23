package com.yompix.kin.core;

import java.io.IOException;

/** Куда складываем принятое. */
public interface Store {
    /** Бросает IOException с понятным человеку текстом, если места нет. */
    Out make(String path, String mime, long size) throws IOException;

    interface Out {
        void write(long pos, byte[] b, int off, int len) throws IOException;
        void done() throws IOException;
        void drop();
    }
}
