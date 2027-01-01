#!/usr/bin/env python3
"""Local SQLite parts inventory; no network or background service."""
import argparse
import csv
import sqlite3
from pathlib import Path
import tempfile

class Inventory:
    def __init__(self, path):
        self.db = sqlite3.connect(path)
        self.db.execute("""CREATE TABLE IF NOT EXISTS parts(
          id INTEGER PRIMARY KEY, name TEXT NOT NULL, value TEXT NOT NULL,
          quantity INTEGER NOT NULL CHECK(quantity >= 0), location TEXT NOT NULL,
          notes TEXT NOT NULL)""")
        self.db.commit()
    def save(self, item, rowid=None):
        name, value, quantity, location, notes = item
        name = name.strip()
        if not name or int(quantity) < 0:
            raise ValueError("Name and nonnegative quantity required")
        data = (name, value.strip(), int(quantity), location.strip(), notes.strip())
        with self.db:
            if rowid is None:
                return self.db.execute("INSERT INTO parts(name,value,quantity,location,notes) VALUES (?,?,?,?,?)", data).lastrowid
            self.db.execute("UPDATE parts SET name=?,value=?,quantity=?,location=?,notes=? WHERE id=?", (*data,rowid))
            return rowid
    def list(self, query=""):
        q = "%" + query + "%"
        return self.db.execute("SELECT id,name,value,quantity,location,notes FROM parts WHERE name LIKE ? OR value LIKE ? OR location LIKE ? OR notes LIKE ? ORDER BY name, id", (q,q,q,q)).fetchall()
    def remove(self, rowid):
        with self.db:
            self.db.execute("DELETE FROM parts WHERE id=?", (rowid,))
    def export(self, path):
        with open(path, "w", newline="", encoding="utf-8-sig") as f:
            w=csv.writer(f)
            w.writerow(("Name","Value","Quantity","Bin","Notes"))
            w.writerows(row[1:] for row in self.list())
    def close(self):
        self.db.close()

def self_test():
    with tempfile.TemporaryDirectory() as d:
        path=Path(d)/"components.sqlite3"
        a=Inventory(path)
        i=a.save(("Resistor","10k","100","A1","test"))
        assert len(a.list("10k"))==1
        a.save(("Resistor","10k","99","B2","quote '"), i)
        assert a.list("B2")[0][3]==99
        assert a.list("' OR 1=1 --")==[]
        try:
            a.save(("Bad","","-1","",""))
        except ValueError:
            pass
        else:
            raise AssertionError("negative quantity accepted")
        a.export(Path(d)/"parts.csv")
        assert "B2" in (Path(d)/"parts.csv").read_text(encoding="utf-8-sig")
        a.close()
        b=Inventory(path)
        assert b.list()[0][0]==i
        b.remove(i)
        assert not b.list()
        b.close()
    print("Inventory self-test OK")

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--self-test", action="store_true")
    args=parser.parse_args()
    if args.self_test:
        self_test()
        return
    import tkinter as tk
    from tkinter import ttk, messagebox, filedialog
    root=tk.Tk()
    root.title("Workshop • Component inventory")
    root.geometry("950x580")
    root.minsize(680,440)
    style=ttk.Style(root)
    style.theme_use("clam")
    style.configure(".", background="#233349", foreground="#f4f7fc", fieldbackground="#33475e", font=("DejaVu Sans",10))
    style.configure("Treeview", background="#192536", foreground="#f4f7fc", fieldbackground="#192536", rowheight=28)
    style.map("Treeview", background=[("selected","#385e88")])
    root.configure(bg="#233349")
    project=Path.home()/"Projects"
    project.mkdir(exist_ok=True)
    path=project/"components.sqlite3"
    db=Inventory(path)
    selected=None
    search=tk.StringVar()
    fields=[tk.StringVar() for _ in range(5)]
    fields[2].set("0")
    title=ttk.Label(root,text="Component inventory",font=("DejaVu Sans",16,"bold"))
    title.pack(anchor="w",padx=14,pady=(14,4))
    status=ttk.Label(root,text=str(path))
    status.pack(anchor="w",padx=14)
    ttk.Label(root,text="Live mode: save the SQLite database or export to an external drive before reboot.").pack(anchor="w",padx=14,pady=4)
    searchbar=ttk.Frame(root)
    searchbar.pack(fill="x",padx=14,pady=6)
    ttk.Label(searchbar,text="Search:").pack(side="left")
    ttk.Entry(searchbar,textvariable=search).pack(side="left",fill="x",expand=True,padx=8)
    columns=("name","value","qty","bin","notes")
    tree=ttk.Treeview(root,columns=columns,show="headings",selectmode="browse")
    for col,label,width in zip(columns,("Component","Value / part","Qty","Bin","Notes"),(180,165,70,100,180)):
        tree.heading(col,text=label)
        tree.column(col,width=width, minwidth=40)
    tree.pack(fill="both",expand=True,padx=14,pady=6)
    form=ttk.Frame(root)
    form.pack(fill="x",padx=14,pady=6)
    for j,(label,v) in enumerate(zip(("Component","Value / part","Qty","Bin","Notes"),fields)):
        ttk.Label(form,text=label).grid(row=0,column=j,sticky="w",padx=3)
        ttk.Entry(form,textvariable=v,width=10).grid(row=1,column=j,sticky="ew",padx=3)
        form.columnconfigure(j,weight=1 if j==2 else 2)
    def refresh(*_):
        tree.delete(*tree.get_children())
        for row in db.list(search.get()):
            tree.insert("", "end", iid=str(row[0]), values=row[1:])
    def clear():
        nonlocal selected
        selected=None
        tree.selection_remove(*tree.selection())
        for v in fields: v.set("")
        fields[2].set("0")
    def select(_):
        nonlocal selected
        items=tree.selection()
        if items:
            selected=int(items[0])
            for v,x in zip(fields,tree.item(items[0],"values")): v.set(x)
    def save():
        try:
            db.save(tuple(v.get() for v in fields),selected)
            clear()
            refresh()
        except (ValueError,sqlite3.Error) as e:
            messagebox.showerror("Cannot save",str(e))
    def remove():
        if selected is not None and messagebox.askyesno("Remove part","Delete selected record?"):
            db.remove(selected)
            clear()
            refresh()
    def export():
        file=filedialog.asksaveasfilename(defaultextension=".csv",filetypes=[("CSV","*.csv")])
        if file:
            try: db.export(file)
            except OSError as e: messagebox.showerror("Export failed",str(e))
    def choose_database():
        nonlocal db,path
        filename=filedialog.asksaveasfilename(title="Open or create inventory on persistent storage",defaultextension=".sqlite3",filetypes=[("SQLite","*.sqlite3")],confirmoverwrite=False)
        if not filename: return
        try:
            new=Inventory(filename)
            db.close()
            db=new
            path=Path(filename)
            status.config(text=str(path))
            clear()
            refresh()
        except (OSError,sqlite3.Error) as e: messagebox.showerror("Cannot open",str(e))
    def backup_database():
        filename=filedialog.asksaveasfilename(title="Save database copy",defaultextension=".sqlite3",filetypes=[("SQLite","*.sqlite3")])
        if filename:
            try:
                if Path(filename).resolve()==path.resolve(): return
                with sqlite3.connect(filename) as destination: db.db.backup(destination)
                messagebox.showinfo("Saved",filename)
            except (OSError,sqlite3.Error) as e: messagebox.showerror("Cannot save",str(e))
    bar=ttk.Frame(root)
    bar.pack(fill="x",padx=14,pady=(4,12))
    for label,fn in (("New",clear),("Save",save),("Delete",remove),("Export CSV",export),("Open/create DB",choose_database),("Save DB copy",backup_database)):
        ttk.Button(bar,text=label,command=fn).pack(side="left",padx=3)
    tree.bind("<<TreeviewSelect>>",select)
    search.trace_add("write",refresh)
    refresh()
    root.mainloop()
    db.close()

if __name__=="__main__":
    main()
