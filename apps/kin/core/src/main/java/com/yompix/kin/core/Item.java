package com.yompix.kin.core;

import java.io.*;

/** Файл, который отдаём. path — имя, у папок с путём внутри: «Отпуск/море.jpg». */
public interface Item {
    String path();
    long size();
    String mime();
    InputStream open(long from) throws IOException;
}
