#!/usr/bin/python3
import gi,subprocess
gi.require_version('Gtk','3.0')
from gi.repository import Gtk,Gdk,GLib
app=Gtk.Application(application_id='local.leeco.TouchHome')
def activate(app):
    if app.get_active_window():
        app.get_active_window().present()
        return
    w=Gtk.ApplicationWindow(application=app,title='主屏幕')
    w.set_icon_name('user-home')
    css=Gtk.CssProvider()
    css.load_from_data(b"""
    window {background: #102238; color: #f3f7fa;}
    #title {font: bold 32px Sans;}
    #date {font: 18px Sans; color: #99dfd2;}
    button {background: #203851; color: #f5f8ff; border: none; border-radius: 20px; padding: 16px; box-shadow: none; text-shadow: none; font: 20px Sans;}
    button:active {background: #286d71;}
    button:hover {background: #29506b;}
    entry {background: #f3f7fa; color: #102238; border: none; border-radius: 16px; padding: 15px; font: 20px Sans;}
    """)
    Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(),css,Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
    container=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=22)
    container.set_border_width(30)
    w.add(container)
    def label(t,n):
        a=Gtk.Label(label=t,xalign=0)
        a.set_name(n)
        container.pack_start(a,False,False,0)
    label('LE MAX 2     /     ARM64','date')
    label('Debian 13','title')
    e=Gtk.Entry()
    e.set_placeholder_text('轻触这里试用屏幕键盘')
    e.set_icon_from_icon_name(Gtk.EntryIconPosition.SECONDARY,'edit-clear-symbolic')
    e.connect('icon-press',lambda *_:e.set_text(''))
    e.connect('button-press-event',lambda *_:subprocess.Popen(['/usr/local/bin/x2-keyboard','Show']) and False)
    container.pack_start(e,False,False,0)
    grid=Gtk.Grid(column_spacing=16,row_spacing=16,column_homogeneous=True,row_homogeneous=True)
    container.pack_start(grid,False,False,0)
    for i,(name,icon,cmd) in enumerate([
      ('文件','folder','thunar'),('终端','utilities-terminal','xfce4-terminal'),
      ('文本编辑','accessories-text-editor','mousepad'),('屏幕键盘','input-keyboard','/usr/local/bin/x2-keyboard ToggleVisible'),
      ('应用程序','view-app-grid-symbolic','xfce4-appfinder'),('系统设置','preferences-system','xfce4-settings-manager'),
      ('Wi-Fi','network-wireless','/usr/local/bin/x2-wifi')]):
        b=Gtk.Button()
        v=Gtk.Box(orientation=Gtk.Orientation.VERTICAL,spacing=10)
        im=Gtk.Image.new_from_icon_name(icon,Gtk.IconSize.DIALOG)
        im.set_pixel_size(54)
        v.add(im)
        v.add(Gtk.Label(label=name))
        b.add(v)
        b.connect('clicked',lambda _,c=cmd:subprocess.Popen(c.split()))
        grid.attach(b,i%2,i//2,1,1)
    w.set_default_size(550,730)
    w.maximize()
    w.show_all()
app.connect('activate',activate)
app.run()
