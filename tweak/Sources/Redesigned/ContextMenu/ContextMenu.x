// Reads the sheet's rows once it has them, and runs what waited for them. Whether they are read.
- (BOOL)readRows {
    if (_groups) return YES;
    UITableView *table = tableIn(self.sheet.viewIfLoaded, 0);
    if (!table || rowCount(table) == 0) return NO;
    CFTimeInterval started = CACurrentMediaTime();
    [table layoutIfNeeded];
    _table = table;
    NSMutableArray<NSArray<SGRSheetRow *> *> *groups = [NSMutableArray array];
    
    // NEW: Set to keep track of what we've already added to prevent duplicates
    NSMutableSet<NSString *> *seenKeys = [NSMutableSet set];

    NSArray<SGRSheetRow *> *header = [self modRows:modRowsIn(table.tableHeaderView)];
    if (header.count) {
        for (SGRSheetRow *row in header) {
            if (row.title.length) {
                NSString *key = [NSString stringWithFormat:@"%@|%@", row.title, row.subtitle ?: @""];
                [seenKeys addObject:key];
            }
        }
        [groups addObject:header];
    }
    
    NSUInteger read = 0;
    for (NSInteger section = 0; section < table.numberOfSections; section++) {
        NSMutableArray<SGRSheetRow *> *rows = [NSMutableArray array];
        for (NSInteger index = 0; index < [table numberOfRowsInSection:section]; index++) {
            SGRSheetRow *row = [self rowAt:[NSIndexPath indexPathForRow:index inSection:section] inTable:table];
            if (row) {
                // NEW: Check for duplicates before adding
                NSString *key = [NSString stringWithFormat:@"%@|%@", row.title ?: @"", row.subtitle ?: @""];
                if (row.title.length && [seenKeys containsObject:key]) {
                    SGLog(@"system menu: skipped duplicate row %@", row.title);
                    continue;
                }
                if (row.title.length) [seenKeys addObject:key];
                
                [rows addObject:row];
            }
        }
        read += rows.count;
        if (rows.count) [groups addObject:rows];
    }
    
    NSArray<SGRSheetRow *> *footer = [self modRows:modRowsIn(table.tableFooterView)];
    if (footer.count) {
        NSMutableArray<SGRSheetRow *> *uniqueFooter = [NSMutableArray array];
        for (SGRSheetRow *row in footer) {
            NSString *key = [NSString stringWithFormat:@"%@|%@", row.title ?: @"", row.subtitle ?: @""];
            if (row.title.length && ![seenKeys containsObject:key]) {
                [seenKeys addObject:key];
                [uniqueFooter addObject:row];
            }
        }
        if (uniqueFooter.count) [groups addObject:uniqueFooter];
    }
    
    _groups = groups;
    CFTimeInterval now = CACurrentMediaTime(), from = self.touchedAt ?: self.takenAt;
    SGLog(@"system menu: %lu of Spotify's rows and %lu of the mod's read in %.0f ms, %.2f s after the %@", (unsigned long)read,
          (unsigned long)(header.count + footer.count), (now - started) * 1000, now - from, self.touchedAt ? @"⋯ touch" : @"takeover");
    if (self.items) [self matchQuick];
    if (self.direct) [self storeRows];

    NSArray<dispatch_block_t> *waiting = _whenRead;
    _whenRead = [NSMutableArray array];
    for (dispatch_block_t block in waiting) block();
    [self refreshQuickRow];
    [self refreshMore];
    return YES;
}